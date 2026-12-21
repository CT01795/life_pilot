import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/model_game_catalog.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

/// Loads the catalog; play history belongs to ControllerGameProgress.
class ControllerGameList extends SafeChangeNotifier {
  ControllerGameList({required this._serviceGame});

  final ServiceGame _serviceGame;
  ModelGameCatalog _catalog = ModelGameCatalog(const []);
  final _loads = RefreshRequestCoordinator();
  int _revision = 0;
  bool _isLoading = false;
  Object? _loadError;

  bool get isLoading => _isLoading;
  Object? get loadError => _loadError;
  Map<String, Map<String, List<ModelGameItem>>> get gamesByCategory =>
      _catalog.gamesByCategory;
  bool get hasCatalog => !_catalog.isEmpty;

  String questionBankGameName(String game) =>
      GameQuestionSourceRules.bankGameName(game);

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
      _catalog = ModelGameCatalog(games);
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
