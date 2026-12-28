import 'package:life_pilot/game/puzzle_map/puzzle_map_assets.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/model_game_catalog.dart';
import 'package:life_pilot/game/model_game_level_picker.dart';
import 'package:life_pilot/game/model_game_resume.dart';
import 'package:life_pilot/game/repository_game_resume.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/utils/logger.dart';

enum GameBankIssue { notDownloaded, empty, tooFew, readFailed }

/// Loads the catalog; play history belongs to ControllerGameProgress.
class ControllerGameList extends SafeChangeNotifier {
  ControllerGameList({required this._serviceGame});

  final ServiceGame _serviceGame;
  final _resumeRepository = const RepositoryGameResume();
  ModelGameCatalog _catalog = ModelGameCatalog(const []);
  final _loads = RefreshRequestCoordinator();
  int _revision = 0;
  bool _isLoading = false;
  Object? _loadError;
  final _bankChecks = <ModelGameResume, GameBankIssue?>{};
  int _bankCheckRevision = 0;

  bool get isLoading => _isLoading;
  Object? get loadError => _loadError;
  Map<String, Map<String, List<ModelGameItem>>> get gamesByCategory =>
      _catalog.gamesByCategory;
  bool get hasCatalog => !_catalog.isEmpty;

  ModelGameItem? findExactGame(String? category, String? name, int? level) =>
      _catalog.findExactGame(category, name, level);

  ModelGameItem? resolveResume(ModelGameResume item, {required bool local}) {
    final game = findExactGame(item.category, item.name, item.level);
    final availableBank = local
        ? item.bank == 'my'
        : item.bank == 'admin' ||
              (item.bank == 'mine' && !_serviceGame.canManageAdminQuestionBank);
    return game?.id == item.id && availableBank ? game : null;
  }

  Future<ModelGameResume?> readResume(String account, bool local) =>
      _resumeRepository.read(account, local);

  Future<void> rememberResume(
    String account,
    bool local,
    ModelGameResume item,
  ) => _resumeRepository.write(account, local, item);

  void invalidateLevelBankChecks() {
    _bankCheckRevision++;
    _bankChecks.clear();
  }

  GameLevelPickerData levelPickerData({
    required List<ModelGameItem> games,
    required String bank,
    required bool deviceOnly,
    required int? selected,
    required int unlockedMaxLevel,
    required Set<(String, int)> passedLevels,
    required bool progressLoading,
    ModelGameResume? resume,
  }) {
    final game = games.first;
    final usesBank = GameQuestionSourceRules.supportsQuestionBank(
      game.gameName,
    );
    GameLevelBankState bankState(ModelGameItem item) {
      if (!usesBank) return GameLevelBankState.available;
      final key = gameResumeFor(item, bank);
      if (!_bankChecks.containsKey(key)) return GameLevelBankState.unchecked;
      return switch (_bankChecks[key]) {
        null => GameLevelBankState.available,
        GameBankIssue.notDownloaded => GameLevelBankState.missing,
        GameBankIssue.empty => GameLevelBankState.empty,
        GameBankIssue.tooFew => GameLevelBankState.tooFew,
        GameBankIssue.readFailed => GameLevelBankState.failed,
      };
    }

    GameLevelBank bankLabel(String key) => !usesBank
        ? GameLevelBank.builtIn
        : deviceOnly
        ? GameLevelBank.device
        : key == 'admin'
        ? GameLevelBank.admin
        : GameLevelBank.personal;

    return (
      gameName: game.gameName,
      bank: bankLabel(bank),
      selected: selected,
      lastPlayed:
          resume != null &&
              games.any(
                (item) =>
                    item.id == resume.id &&
                    item.gameType == resume.category &&
                    item.gameName == resume.name &&
                    item.level == resume.level &&
                    isPlayableGameLevel(
                      item.gameName,
                      item.level,
                      unlockedMaxLevel,
                    ),
              )
          ? (level: resume.level, bank: bankLabel(resume.bank))
          : null,
      progressLoading: progressLoading,
      levels: List.unmodifiable([
        for (final item in games)
          (
            id: item.id,
            level: item.level,
            unlocked: isPlayableGameLevel(
              item.gameName,
              item.level,
              unlockedMaxLevel,
            ),
            passed:
                passedLevels.contains((item.id, item.level)) ||
                (!isPuzzleMap(item.gameName) &&
                    unlockedMaxLevel > 1 &&
                    item.level == unlockedMaxLevel - 1),
            bankState: bankState(item),
          ),
      ]),
    );
  }

  Future<GameBankIssue?> checkBank(ModelGameResume item) async {
    final revision = _bankCheckRevision;
    final issue = await _readBankIssue(item);
    if (!notifierDisposed && revision == _bankCheckRevision) {
      _bankChecks[item] = issue;
    }
    return issue;
  }

  Future<GameBankIssue?> _readBankIssue(ModelGameResume item) async {
    if (!GameQuestionSourceRules.supportsQuestionBank(item.name)) return null;
    try {
      final availability = await _serviceGame.getQuestionBankAvailability(
        gameName: item.name,
        level: item.level,
        questionBank: item.bank,
      );
      if (availability.canPlay) return null;
      if (availability.hasLocalBank == false) {
        return GameBankIssue.notDownloaded;
      }
      if (availability.hasLocalBank == true &&
          availability.questionCount == 0) {
        return GameBankIssue.empty;
      }
      return availability.requiresThreeInGroup
          ? GameBankIssue.tooFew
          : GameBankIssue.empty;
    } catch (error, stackTrace) {
      logger.e(
        'Check question bank availability failed',
        error: error,
        stackTrace: stackTrace,
      );
      return GameBankIssue.readFailed;
    }
  }

  int launchLevel(ModelGameItem game, {required bool pinOffline}) =>
      pinOffline && isGamePracticeId(game.id) ? -1 : game.level;

  bool canManageCloudQuestionBank(
    ControllerAuth? auth, {
    required bool deviceOnly,
  }) =>
      !deviceOnly &&
      auth?.isLoggedIn == true &&
      _serviceGame.canManageAdminQuestionBank;

  // The deployed catalog RPC is not defined in this repository. Preserve its
  // existing operator gate separately from the question-bank owner check.
  bool canCreateCloudLevel(ControllerAuth auth, {required bool deviceOnly}) =>
      !notifierDisposed &&
      !deviceOnly &&
      auth.preferredStorage == DataStorageLocation.cloud &&
      !auth.isAnonymous &&
      normalizedTextEquals(
        auth.currentAccount,
        AuthConstants.systemEventOwnerEmail,
      );

  Future<void> createCloudLevel({
    required ControllerAuth auth,
    required bool deviceOnly,
    required bool Function() isCurrent,
    required String gameType,
    required String gameName,
    required int level,
  }) async {
    if (!isCurrent() || !canCreateCloudLevel(auth, deviceOnly: deviceOnly)) {
      throw StateError('Cloud game level creation is unavailable');
    }
    await _serviceGame.createGameLevel(
      gameType: gameType,
      gameName: gameName,
      level: level,
    );
  }

  ModelGameItem? findGame({String? gameType, String? gameName, int? level}) =>
      _catalog.findGame(gameType: gameType, gameName: gameName, level: level);

  ModelGameItem? resolveCatalogSelection({
    String? category,
    String? name,
    int? level,
  }) => _catalog.resolveSelection(category: category, name: name, level: level);

  /// Ordinary callers share the active read; a write queues a fresh read.
  Future<void> loadGames({bool force = false}) {
    if (notifierDisposed) return Future.value();
    if (force) invalidateLevelBankChecks();
    if (force && _loads.isRunning) _revision++;
    return _loads.run(() => _loadGames(force: force), force: force);
  }

  Future<void> _loadGames({required bool force}) async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    bool current() => !notifierDisposed && revision == _revision;
    _isLoading = true;
    _loadError = null;
    notifyListeners();
    try {
      // A listener may close the page before the service read starts.
      if (!current()) return;
      final games = await _serviceGame.fetchGames(force: force);
      if (!current()) return;
      _catalog = ModelGameCatalog(
        games.where(
          (game) =>
              !isPuzzleMap(game.gameName) ||
              verifiedPuzzleMaps.containsKey(game.level),
        ),
      );
    } catch (error) {
      if (current()) {
        _loadError = error;
        rethrow;
      }
    } finally {
      if (current()) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }
}
