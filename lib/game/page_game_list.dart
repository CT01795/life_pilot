import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
// ignore_for_file: deprecated_member_use

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:life_pilot/game/widgets_game_level_picker.dart';
import 'package:life_pilot/game/mario_translation/controller_game_mario_translation.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/game/controller_game_launch.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_list.dart';
import 'package:life_pilot/game/controller_game_progress.dart';
import 'package:life_pilot/game/game_question_bank_visibility.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/page_game_question_create.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/game/page_game_my_questions.dart';
import 'package:life_pilot/game/mario_translation/page_game_mario_translation.dart';
import 'package:life_pilot/game/social/page_game_social.dart';
import 'package:life_pilot/game/social/page_game_social_question_create.dart';
import 'package:life_pilot/game/social/page_game_social_questions.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_resume.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/game/grammar/page_game_grammar.dart';
import 'package:life_pilot/game/puzzle_map/page_game_puzzle_map.dart';
import 'package:life_pilot/game/sentence/page_game_sentence.dart';
import 'package:life_pilot/game/speaking/page_game_speaking.dart';
import 'package:life_pilot/game/steam_monomino/page_game_steam_monomino.dart';
import 'package:life_pilot/game/steam_polyomino/page_game_steam_polyomino.dart';
import 'package:life_pilot/game/word_search/page_game_word_search.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/steam_scratch/page_game_steam_scratch.dart';
import 'package:life_pilot/game/translation/page_game_translation.dart';
import 'package:life_pilot/game/steam_scratch_maze/page_game_steam_scratch_maze.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/widgets_offline_game_lease.dart';
import 'package:life_pilot/game/widgets_question_management_navigation.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:provider/provider.dart';

import '../utils/logger.dart';

class PageGameList extends StatefulWidget {
  const PageGameList({super.key, this.service}) : offline = null;

  const PageGameList.offline({
    super.key,
    required ServiceOfflineGame this.offline,
  }) : service = null;

  final ServiceGame? service;
  final ServiceOfflineGame? offline;

  @override
  State<PageGameList> createState() => _PageGameListState();
}

class _PageGameListState extends State<PageGameList> {
  late ControllerGameProgress _progressController;
  // 範例遊戲類別與遊戲名稱
  late ControllerGameList controllerGameList;
  late final ServiceGame _serviceGame;
  String? selectedCategory;
  String? selectedGameName;
  int? selectedLevel;
  String selectedQuestionBank = 'admin';
  bool _isOpeningGame = false;
  final _launch = ControllerGameLaunch();
  bool _isLocalStorage = false;
  RouteViewScope? _menuScope;
  int _menuRevision = 0;
  bool _readResume = false;
  ModelGameResume? _resume;
  ModelGameResume? _unavailableResume;
  ({ModelGameResume selection, GameBankIssue issue, bool fromResume})?
  _bankFeedback;

  bool get _isQuestionBankAdmin =>
      controllerGameList.canManageCloudQuestionBank(
        widget.offline == null ? context.read<ControllerAuth>() : null,
        deviceOnly: _isLocalStorage,
      );

  bool get _canCreateCloudLevel =>
      widget.offline == null &&
      controllerGameList.canCreateCloudLevel(
        context.read<ControllerAuth>(),
        deviceOnly: _isLocalStorage,
      );

  String get _effectiveQuestionBank => _isLocalStorage
      ? 'my'
      : _isQuestionBankAdmin && selectedQuestionBank == 'mine'
      ? 'admin'
      : selectedQuestionBank;

  @override
  void initState() {
    super.initState();
    _serviceGame = widget.offline ?? widget.service ?? ServiceGame();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final storesLocally =
        widget.offline != null ||
        context.watch<ControllerAuth>().preferredStorage ==
            DataStorageLocation.local;
    if (_menuScope?.isCurrent() == true && _isLocalStorage == storesLocally) {
      return;
    }
    if (_menuScope != null) _disposeControllers();
    _menuScope = _captureGameRouteScope();
    final revision = ++_menuRevision;
    _isLocalStorage = storesLocally;
    _launch.selectionChanged();
    selectedCategory = null;
    selectedGameName = null;
    selectedLevel = null;
    selectedQuestionBank = storesLocally ? 'mine' : 'admin';
    _isOpeningGame = false;
    _readResume = false;
    _resume = null;
    _unavailableResume = null;
    _bankFeedback = null;
    final currentAccount =
        widget.offline?.profile.account ??
        context.read<ControllerAuth>().currentAccount ??
        AuthConstants.guest;
    controllerGameList = ControllerGameList(serviceGame: _serviceGame)
      ..addListener(_onDataChanged);
    _progressController = ControllerGameProgress(
      service: _serviceGame,
      userName: currentAccount,
    )..addListener(_onDataChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          revision == _menuRevision &&
          _menuScope?.isCurrent() == true) {
        _loadData();
      }
    });
  }

  Future<void> _loadData({bool force = false}) async {
    final scope = _captureGameRouteScope();
    final local = _isLocalStorage;
    try {
      await controllerGameList.loadGames(force: force);
      if (!scope.isCurrent() || local != _isLocalStorage) return;
      if (!_readResume) {
        _readResume = true;
        ModelGameResume? bookmark;
        try {
          bookmark = await controllerGameList.readResume(
            _progressController.userName,
            local,
          );
        } catch (error) {
          logger.w('Could not read the game bookmark', error: error);
        }
        if (!scope.isCurrent() || local != _isLocalStorage) return;
        setState(() => _resume = bookmark);
      }
      final bookmark = _resume;
      if (selectedGameName == null) {
        final saved = bookmark == null
            ? null
            : controllerGameList.resolveResume(bookmark, local: local);
        final game = bookmark == null
            ? controllerGameList.resolveCatalogSelection()
            : saved;
        if (game != null) {
          _selectGame(game, bank: saved == null ? null : bookmark!.bank);
          final loaded = await _loadUserProgress(selectDefault: saved == null);
          if (loaded && bookmark != null && scope.isCurrent()) {
            _validateVisibleResume();
          }
        }
      } else if (selectedGameItem != null) {
        if (await _loadUserProgress() && scope.isCurrent()) {
          _validateVisibleResume();
        }
      }
    } catch (error, stackTrace) {
      logger.e('Load games failed', error: error, stackTrace: stackTrace);
    }
  }

  void _validateVisibleResume() {
    final resume = _resume;
    if (resume == null ||
        resume.category != selectedCategory ||
        resume.name != selectedGameName) {
      return;
    }
    final unavailable =
        resume.level > _progressController.unlockedMaxLevel ||
        _progressController.recordedAttempts(resume).isEmpty;
    setState(() => _unavailableResume = unavailable ? resume : null);
  }

  void _selectGame(ModelGameItem game, {String? bank}) {
    _launch.selectionChanged();
    setState(() {
      selectedCategory = game.gameType;
      selectedGameName = game.gameName;
      selectedLevel = game.level;
      if (bank != null) selectedQuestionBank = bank == 'my' ? 'mine' : bank;
      _bankFeedback = null;
    });
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  Future<bool> _loadUserProgress({bool selectDefault = false}) async {
    final category = selectedCategory;
    final gameName = selectedGameName;
    if (category == null || gameName == null) return false;
    final selection = _currentLaunchSelection();
    final scope = _captureGameRouteScope();
    final isCurrent = _launch.capture(
      selection: selection,
      currentSelection: _currentLaunchSelection,
      isSessionCurrent: scope.isCurrent,
    );
    final result = await _progressController.load(
      gameType: category,
      gameName: gameName,
    );
    if (!isCurrent() || result != true) return false;
    if (!selectDefault) return true;
    final levels = controllerGameList.gamesByCategory[category]?[gameName];
    if (levels == null) return false;
    final level = _progressController.resolveSelectedLevel(
      levels.map((game) => game.level),
    );
    if (level != null && level != selectedLevel) {
      setState(() => selectedLevel = level);
    }
    return true;
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _progressController.removeListener(_onDataChanged);
    _progressController.dispose();
    controllerGameList.removeListener(_onDataChanged);
    controllerGameList.dispose();
  }

  ModelGameItem? get selectedGameItem => controllerGameList.findExactGame(
    selectedCategory,
    selectedGameName,
    selectedLevel,
  );

  bool get _supportsQuestionBank =>
      GameQuestionSourceRules.supportsQuestionBank(selectedGameName ?? '');

  ModelGameResume? _currentLaunchSelection() {
    final game = selectedGameItem;
    return game == null ? null : gameResumeFor(game, _effectiveQuestionBank);
  }

  bool get _isSocialGame => (selectedGameName?.toLowerCase() ?? '') == 'social';

  bool get _showQuestionManagementActions =>
      widget.offline?.isUnlocked ??
      GameQuestionBankVisibility.showManagementActions(
        isAdmin: _isQuestionBankAdmin,
        selectedQuestionBank: selectedQuestionBank,
      );

  Future<void> _openQuestions({required bool create}) => _launch
      .runQuestionNavigation(() => _openSelectedQuestions(create: create));

  Future<void> _openSelectedQuestions({required bool create}) async {
    final game = selectedGameName;
    if (game == null ||
        !_supportsQuestionBank ||
        !_showQuestionManagementActions) {
      return;
    }
    final offline = widget.offline;
    final scope = _captureGameRouteScope();
    if (!scope.isCurrent()) return;
    (String?, String?, int?, String) selection() => (
      selectedCategory,
      selectedGameName,
      selectedLevel,
      _effectiveQuestionBank,
    );
    final isSelectionCurrent = _launch.capture(
      selection: selection(),
      currentSelection: selection,
      isSessionCurrent: scope.isCurrent,
    );
    final questionService = offline?.questionManagementService;
    final gameName = GameQuestionSourceRules.bankGameName(game);
    final level = selectedLevel ?? 1;
    final social = _isSocialGame;
    final Widget page = social
        ? (create
              ? PageGameSocialQuestionCreate(
                  service: questionService,
                  initialLevel: level,
                )
              : PageGameSocialQuestions(
                  service: questionService,
                  initialLevel: level,
                ))
        : (create
              ? PageGameQuestionCreate(
                  gameName: gameName,
                  initialLevel: level,
                  service: questionService,
                )
              : PageGameMyQuestions(
                  gameName: gameName,
                  initialLevel: level,
                  service: questionService,
                ));
    final added = await openGameQuestionRoute(
      context,
      child: page,
      scope: scope,
    );
    // Successful local writes advance only the affected bank's revision.
    if (create && added == true && offline == null && isSelectionCurrent()) {
      if (selectedQuestionBank != 'mine') _launch.selectionChanged();
      setState(() => selectedQuestionBank = 'mine');
    }
  }

  WidgetBuilder? _gamePageBuilder(ModelGameItem game, String bank) {
    final offline = widget.offline;
    final level = controllerGameList.launchLevel(
      game,
      pinOffline: offline != null,
    );
    final id = game.id;
    return switch (game.gameName.toLowerCase()) {
      'mario translation' => (context) => _buildMarioGamePage(
        context,
        game,
        offline: offline,
        level: level,
        bank: bank,
      ),
      'social' => (_) => PageGameSocial(
        gameId: id,
        gameLevel: level,
        questionBank: bank,
        offline: offline,
      ),
      'puzzle map' => (_) => PageGamePuzzleMap(
        gameId: id,
        gameLevel: game.level,
        offline: offline,
      ),
      'monomino' => (_) => PageGameSteamMonomino(
        gameId: id,
        gameLevel: game.level,
        offline: offline,
      ),
      'polyomino' => (_) => PageGameSteamPolyomino(
        gameId: id,
        gameLevel: game.level,
        offline: offline,
      ),
      'scratch' => (_) => PageGameSteamScratch(
        gameId: id,
        gameLevel: game.level,
        offline: offline,
      ),
      'scratch (maze)' => (_) => PageGameSteamScratchMaze(
        gameId: id,
        gameLevel: game.level,
        offline: offline,
      ),
      'word searching' => (_) => PageGameWordSearch(
        gameId: id,
        gameLevel: level,
        questionBank: bank,
        offline: offline,
      ),
      'word and sentence builder' => (_) => PageGameSentence(
        gameId: id,
        gameLevel: level,
        questionBank: bank,
        offline: offline,
      ),
      'english rpg adventure' => (_) => PageGameGrammar(
        gameId: id,
        gameLevel: level,
        questionBank: bank,
        offline: offline,
      ),
      'speaking' =>
        offline == null
            ? (_) => PageGameSpeaking(
                gameId: id,
                gameLevel: level,
                questionBank: bank,
              )
            : null,
      final name when name.contains('translation') =>
        (_) => offline == null
            ? PageGameTranslation(
                gameId: id,
                gameLevel: level,
                gameName: game.gameName,
                questionBank: bank,
              )
            : PageGameTranslation.offline(
                offlineSource: offline,
                offlineOwner: offline.profile.account,
                gameName: game.gameName,
                gameId: id,
                gameLevel: level,
              ),
      _ => null,
    };
  }

  Widget _buildMarioGamePage(
    BuildContext gameContext,
    ModelGameItem game, {
    ServiceOfflineGame? offline,
    int? level,
    required String bank,
  }) {
    final gameLoc = AppLocalizations.of(gameContext)!;
    final game1 = PageGameMarioTranslation(
      gameId: game.id,
      gameLevel: level ?? game.level,
      questionBank: bank,
      userName:
          offline?.profile.account ??
          gameContext.read<ControllerAuth>().currentAccount ??
          AuthConstants.guest,
      service: _serviceGame,
      deviceSpeechOnly: _isLocalStorage || offline != null,
      scoreLabel: gameLoc.gameScore,
      questionLabel: gameLoc.question,
      onFinished: () {
        if (gameContext.mounted &&
            ModalRoute.of(gameContext)?.isCurrent == true) {
          Navigator.of(gameContext).pop(true);
        }
      },
    );
    return Scaffold(
      body: Stack(
        children: [
          GameWidget(
            game: game1,
            loadingBuilder: (context) =>
                const Center(child: CircularProgressIndicator()),
            errorBuilder: (context, error) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(gameLoc.unknownError),
                  Gaps.h8,
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(gameLoc.back),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: SafeArea(
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: gameLoc.back,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.maybePop(gameContext),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: GameHelpButton(
                description: gameLoc.gameInstructionsMarioTranslation,
              ),
            ),
          ),
          Positioned(
            top: 88,
            left: 96,
            right: 16,
            height: 64,
            child: FutureBuilder<ControllerGameMarioTranslation>(
              future: game1.controllerReady,
              builder: (_, snapshot) {
                final controller = snapshot.data;
                if (controller == null) return const SizedBox.shrink();
                return ListenableBuilder(
                  listenable: controller,
                  builder: (_, _) {
                    final text = controller.currentQuestion?.question;
                    if (text == null ||
                        text.isEmpty ||
                        !controller.canSpeak(text)) {
                      return const SizedBox.shrink();
                    }
                    return GameSpeechTooltip(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => controller.speak(text),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center, // 水平置中
              children: [
                Tooltip(
                  message: gameLoc.moveLeft,
                  child: GestureDetector(
                    onTapDown: (_) {
                      if (game1.isLoaded) {
                        game1.player.moveLeft(true);
                      }
                    },
                    onTapUp: (_) {
                      if (game1.isLoaded) {
                        game1.player.moveLeft(false);
                      }
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: GameColors.buttonBase,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white70,
                        size: 60,
                      ),
                    ),
                  ),
                ),
                Gaps.w16,
                Tooltip(
                  message: gameLoc.moveRight,
                  child: GestureDetector(
                    onTapDown: (_) {
                      if (game1.isLoaded) {
                        game1.player.moveRight(true);
                      }
                    },
                    onTapUp: (_) {
                      if (game1.isLoaded) {
                        game1.player.moveRight(false);
                      }
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: GameColors.buttonBase,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white70,
                        size: 60,
                      ),
                    ),
                  ),
                ),
                Gaps.w16,
                Tooltip(
                  message: gameLoc.jump,
                  child: GestureDetector(
                    onTap: () {
                      if (game1.isLoaded) {
                        game1.player.jump();
                      }
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: GameColors.buttonAccent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white70,
                        size: 60,
                      ),
                    ),
                  ),
                ),
                Gaps.w16,
                Tooltip(
                  message: gameLoc.shoot,
                  child: GestureDetector(
                    onTap: () async {
                      if (game1.isLoaded) {
                        await game1.shoot();
                      }
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Color(0xFFC94B4B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Icon(Icons.circle, color: Colors.white70),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateGameLevel() async {
    if (!_canCreateCloudLevel ||
        selectedCategory == null ||
        selectedGameName == null) {
      return;
    }
    final auth = context.read<ControllerAuth>();
    final scope = _captureGameRouteScope();
    if (!scope.isCurrent()) return;
    final loc = AppLocalizations.of(context)!;
    final gameType = selectedCategory!;
    final gameName = selectedGameName!;
    final levels = controllerGameList.gamesByCategory[gameType]![gameName]!;
    if (levels.isEmpty) return;
    final currentMaxLevel = levels
        .map((item) => item.level)
        .reduce((current, value) => current > value ? current : value);
    final nextLevel = currentMaxLevel + 1;
    final controller = TextEditingController(text: '$nextLevel');
    String? errorText;
    var saving = false;
    final created =
        await showProtectedDialog<bool>(
          context: context,
          scope: scope,
          builder: (dialogContext) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              scrollable: true,
              title: Text('${loc.add} ${loc.gameLevel}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$gameType · $gameName'),
                  Text('${loc.gameLevel}: $currentMaxLevel →'),
                  Gaps.h16,
                  TextField(
                    controller: controller,
                    autofocus: true,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: loc.gameLevel,
                      errorText: errorText,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: Text(loc.cancel),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!scope.isCurrent() || !_canCreateCloudLevel) {
                            return;
                          }
                          final level = tryParseIntValue(controller.text);
                          if (level == null ||
                              level <= currentMaxLevel ||
                              level > 999) {
                            setDialogState(
                              () => errorText = '${currentMaxLevel + 1}–999',
                            );
                            return;
                          }
                          setDialogState(() {
                            saving = true;
                            errorText = null;
                          });
                          try {
                            await controllerGameList.createCloudLevel(
                              auth: auth,
                              deviceOnly: _isLocalStorage,
                              isCurrent: scope.isCurrent,
                              gameType: gameType,
                              gameName: gameName,
                              level: level,
                            );
                            if (dialogContext.mounted && scope.isCurrent()) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on DuplicateGameLevelException {
                            if (dialogContext.mounted && scope.isCurrent()) {
                              setDialogState(() {
                                saving = false;
                                errorText = '${currentMaxLevel + 1}–999';
                              });
                            }
                          } catch (error, stackTrace) {
                            logger.e(
                              'Create game level failed',
                              error: error,
                              stackTrace: stackTrace,
                            );
                            if (dialogContext.mounted && scope.isCurrent()) {
                              setDialogState(() {
                                saving = false;
                                errorText = loc.unknownError;
                              });
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(loc.save),
                ),
              ],
            ),
          ),
        ) ??
        false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });
    if (created && scope.isCurrent()) {
      try {
        await controllerGameList.loadGames(force: true);
      } catch (error, stackTrace) {
        // The write succeeded. Report the read failure without retrying it.
        logger.e(
          'Reload game catalog after creation failed',
          error: error,
          stackTrace: stackTrace,
        );
        if (scope.isCurrent()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.dashboardLoadFailed),
            ),
          );
        }
        return;
      }
      if (!scope.isCurrent()) return;
      final createdLevels =
          controllerGameList.gamesByCategory[gameType]?[gameName];
      setState(() {
        selectedCategory = gameType;
        selectedGameName = gameName;
        selectedLevel = createdLevels == null || createdLevels.isEmpty
            ? null
            : createdLevels.first.level;
      });
      await _loadUserProgress(selectDefault: true);
    }
  }

  RouteViewScope _captureGameRouteScope() {
    final offline = widget.offline;
    final session = offline == null
        ? capturePersonalDataRouteScope(context.read<ControllerAuth>())
        : (changes: offline.leaseChanges, isCurrent: () => offline.isUnlocked);
    return (
      changes: session.changes,
      isCurrent: () =>
          mounted && identical(widget.offline, offline) && session.isCurrent(),
    );
  }

  Future<void> _chooseLevel() async {
    (String?, String?, int?, int) selection() => (
      selectedCategory,
      selectedGameName,
      selectedLevel,
      _progressController.unlockedMaxLevel,
    );

    List<int> levels() => [
      for (final game
          in controllerGameList
                  .gamesByCategory[selectedCategory]?[selectedGameName] ??
              const <ModelGameItem>[])
        game.level,
    ];

    final available = levels();
    if (available.isEmpty) return;
    final original = selection();
    final session = _captureGameRouteScope();
    final isCurrent = _launch.capture(
      selection: original,
      currentSelection: selection,
      isSessionCurrent: () =>
          session.isCurrent() && listEquals(available, levels()),
    );
    final result = await showGameLevelPicker(
      context,
      levels: available,
      selected: original.$3,
      unlockedMaxLevel: original.$4,
      scope: (
        changes: Listenable.merge([
          session.changes,
          controllerGameList,
          _progressController,
        ]),
        isCurrent: isCurrent,
      ),
    );
    if (result == null || !isCurrent() || result == selectedLevel) return;
    _launch.selectionChanged();
    setState(() {
      selectedLevel = result;
      _bankFeedback = null;
    });
  }

  Future<void> _startGame({ModelGameResume? resume}) async {
    if (_isOpeningGame) return;
    final local = _isLocalStorage;
    final game = resume == null
        ? selectedGameItem
        : controllerGameList.resolveResume(resume, local: local);
    if (game == null) return;
    final session = _captureGameRouteScope();
    final menuRevision = _menuRevision;
    final offline = widget.offline;
    if (!session.isCurrent()) return;
    setState(() => _isOpeningGame = true);
    try {
      if (resume != null && resume != _currentLaunchSelection()) {
        _selectGame(game, bank: resume.bank);
      }
      final selection = _currentLaunchSelection();
      if (selection == null || (resume != null && resume != selection)) return;
      final isCurrent = _launch.capture(
        selection: selection,
        currentSelection: _currentLaunchSelection,
        isSessionCurrent: session.isCurrent,
      );
      setState(() => _bankFeedback = null);
      if (resume != null && !await _loadUserProgress()) return;
      if (!isCurrent()) return;
      final recordedAttempts = _progressController.recordedAttempts(selection);
      if (game.level > _progressController.unlockedMaxLevel ||
          (resume != null && recordedAttempts.isEmpty)) {
        if (resume != null) setState(() => _unavailableResume = resume);
        return;
      }
      final issue = await controllerGameList.checkBank(selection);
      if (!isCurrent()) return;
      if (issue != null) {
        setState(
          () => _bankFeedback = (
            selection: selection,
            issue: issue,
            fromResume: resume != null,
          ),
        );
        return;
      }
      final builder = _gamePageBuilder(game, selection.bank);
      if (builder == null) return;
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (gameContext) {
            if (!session.isCurrent()) {
              return WidgetsRouteScope(
                changes: session.changes,
                isCurrent: session.isCurrent,
                child: const SizedBox.shrink(),
              );
            }
            final page = GameExitGuard(child: builder(gameContext));
            if (offline != null) {
              return WidgetsOfflineGameLease(service: offline, child: page);
            }
            return WidgetsRouteScope(
              changes: session.changes,
              isCurrent: session.isCurrent,
              child: page,
            );
          },
        ),
      );
      if (isCurrent() &&
          result == true &&
          await _loadUserProgress() &&
          isCurrent() &&
          _progressController
              .recordedAttempts(selection)
              .difference(recordedAttempts)
              .isNotEmpty) {
        setState(() {
          _resume = selection;
          _unavailableResume = null;
        });
        try {
          await controllerGameList.rememberResume(
            _progressController.userName,
            local,
            selection,
          );
        } catch (error) {
          logger.w('Could not save the game bookmark', error: error);
        }
      }
    } finally {
      if (mounted && menuRevision == _menuRevision) {
        setState(() => _isOpeningGame = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final loc = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final localeName = Localizations.localeOf(context).toString();
    final currentYearDateFormat = DateFormat('MM/dd HH:mm', localeName);
    final previousYearDateFormat = DateFormat('yyyy/MM/dd HH:mm', localeName);
    Widget shell(Widget body) => Scaffold(
      appBar: widget.offline == null ? null : AppBar(title: Text(loc.game)),
      body: body,
    );
    final hasCatalog = controllerGameList.hasCatalog;
    if (!hasCatalog && controllerGameList.isLoading) {
      return shell(const Center(child: CircularProgressIndicator()));
    }
    if (!hasCatalog && controllerGameList.loadError != null) {
      return shell(
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(loc.unknownError),
              Gaps.h8,
              ElevatedButton(
                onPressed: () => _loadData(force: true),
                child: Text(loc.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (!hasCatalog) {
      return shell(Center(child: Text(loc.noData)));
    }

    final gameMap = selectedCategory != null
        ? controllerGameList.gamesByCategory[selectedCategory!]
        : null;
    final levelList = gameMap?[selectedGameName];
    final recentStats = _progressController.summary;
    final unlockedMaxLevel = _progressController.unlockedMaxLevel;
    final userProgress = _progressController.records;
    final isLoadingProgress = _progressController.isLoading;
    final isLoadingMoreProgress = _progressController.isLoadingMore;
    final hasMoreProgress = _progressController.hasMore;
    final resume = _resume;
    final resumeGame = resume == null
        ? null
        : controllerGameList.resolveResume(resume, local: _isLocalStorage);
    final feedback = _bankFeedback;
    final bankIssue = feedback?.selection == _currentLaunchSelection()
        ? feedback?.issue
        : null;
    final resumeNeedsSelection =
        resume != null &&
        (resumeGame == null ||
            resume == _unavailableResume ||
            (resume == feedback?.selection &&
                feedback?.issue != GameBankIssue.readFailed));
    final selectionMissing =
        selectedGameName != null && selectedGameItem == null;

    return shell(
      Padding(
        padding: Insets.all8,
        child: ListView(
          children: [
            if (controllerGameList.isLoading)
              const LinearProgressIndicator()
            else if (controllerGameList.loadError != null)
              WidgetsLoadError(onRetry: () => _loadData(force: true))
            else
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: loc.refreshList,
                  onPressed: () => _loadData(force: true),
                  icon: const Icon(Icons.refresh),
                ),
              ),
            if (resume != null)
              GameNotebookCard(
                key: const ValueKey('game-resume-card'),
                icon: Icons.bookmark_outline_rounded,
                title: loc.gameContinue,
                tone: DashboardNotebookTone.honey,
                children: [
                  Text(
                    '${resume.name} · ${loc.gameLevel} ${resume.level}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (GameQuestionSourceRules.supportsQuestionBank(resume.name))
                    Text(
                      resume.bank == 'admin'
                          ? loc.adminQuestionBank
                          : loc.myQuestionBank,
                    ),
                  if (resumeNeedsSelection)
                    Text(loc.gameSelectionExpired)
                  else ...[
                    Gaps.h8,
                    FilledButton.tonalIcon(
                      onPressed: _isOpeningGame
                          ? null
                          : () => _startGame(resume: resume),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(loc.gameContinue),
                    ),
                  ],
                ],
              )
            else if (userProgress.isNotEmpty)
              GameNotebookCard(
                icon: Icons.bookmark_outline_rounded,
                title: loc.gameProgressNote,
                tone: DashboardNotebookTone.honey,
                children: [Text(loc.gameResumeUnknown)],
              ),
            GameNotebookCard(
              icon: Icons.sports_esports_outlined,
              title: loc.gameChoose,
              children: [
                if (selectionMissing) Text(loc.gameSelectionExpired),
                DropdownButtonFormField<String>(
                  key: ValueKey('category|$selectedCategory'),
                  isExpanded: true,
                  initialValue: gameMap == null ? null : selectedCategory,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) async {
                    if (value != null) {
                      final gamesMap =
                          controllerGameList.gamesByCategory[value];
                      if (gamesMap == null || gamesMap.isEmpty) return;
                      final nextGameName = gamesMap.keys.first;
                      final levels = gamesMap[nextGameName];
                      if (levels == null || levels.isEmpty) return;
                      _selectGame(levels.first);
                      await _loadUserProgress(selectDefault: true);
                    }
                  },
                  items: controllerGameList.gamesByCategory.keys
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(
                            cat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                ),
                Gaps.h16,
                // 遊戲名稱
                DropdownButtonFormField<String>(
                  key: ValueKey('game|$selectedGameName'),
                  isExpanded: true,
                  initialValue: levelList == null ? null : selectedGameName,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) async {
                    if (value != null && selectedCategory != null) {
                      final levels = controllerGameList
                          .gamesByCategory[selectedCategory!]?[value];
                      if (levels == null || levels.isEmpty) return;
                      _selectGame(levels.first);
                      await _loadUserProgress(selectDefault: true);
                    }
                  },
                  items: gameMap?.keys
                      .map(
                        (gameName) => DropdownMenuItem(
                          value: gameName,
                          child: Text(
                            gameName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                ),
                Gaps.h16,
                // 關卡選單
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  onPressed: levelList == null ? null : _chooseLevel,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${loc.gameLevel} ${selectedLevel ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
                if (levelList != null && levelList.isNotEmpty) ...[
                  Gaps.h8,
                  _GameProgressOverview(
                    passedLevels: (unlockedMaxLevel - 1).clamp(
                      0,
                      levelList.length,
                    ),
                    totalLevels: levelList.length,
                    recentBestScore: recentStats.bestScore,
                    recentAttempts: recentStats.attempts,
                    recentPassed: recentStats.passed,
                    isLoading: isLoadingProgress,
                  ),
                ],
                Gaps.h16,
                if (_supportsQuestionBank) ...[
                  if (_isLocalStorage)
                    Card(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      child: ListTile(
                        leading: const Icon(Icons.smartphone_outlined),
                        title: Text(loc.myQuestionBank),
                        subtitle: Text(loc.localQuestionBankOnly),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      key: ValueKey(selectedQuestionBank),
                      initialValue: selectedQuestionBank,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: loc.questionBank,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'admin',
                          child: Text(loc.adminQuestionBank),
                        ),
                        DropdownMenuItem(
                          value: 'mine',
                          child: Text(loc.myQuestionBank),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          if (value != selectedQuestionBank) {
                            _launch.selectionChanged();
                          }
                          setState(() {
                            selectedQuestionBank = value;
                            _bankFeedback = null;
                          });
                        }
                      },
                    ),
                  Gaps.h16,
                ],
                FilledButton.icon(
                  onPressed:
                      !_isOpeningGame &&
                          !isLoadingProgress &&
                          selectedGameItem != null &&
                          selectedLevel! <= unlockedMaxLevel
                      ? _startGame
                      : null,
                  icon: _isOpeningGame
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(loc.gameStart),
                ),
                if (bankIssue != null) ...[
                  Gaps.h8,
                  Semantics(
                    liveRegion: true,
                    child: Text(switch (bankIssue) {
                      GameBankIssue.notDownloaded => loc.gameBankNotDownloaded,
                      GameBankIssue.empty =>
                        _isLocalStorage
                            ? loc.gameBankNoPlayable
                            : loc.questionBankInsufficient,
                      GameBankIssue.tooFew => loc.threeQuestionsRequired,
                      GameBankIssue.readFailed => loc.gameBankReadFailed,
                    }),
                  ),
                  if (bankIssue == GameBankIssue.readFailed)
                    OutlinedButton.icon(
                      onPressed: _isOpeningGame
                          ? null
                          : () {
                              if (feedback?.selection !=
                                  _currentLaunchSelection()) {
                                return;
                              }
                              _startGame(
                                resume: feedback!.fromResume ? resume : null,
                              );
                            },
                      icon: const Icon(Icons.refresh),
                      label: Text(loc.retry),
                    ),
                ],
              ],
            ),
            if ((_supportsQuestionBank && _showQuestionManagementActions) ||
                _canCreateCloudLevel)
              ExpansionTile(
                key: const PageStorageKey('game-management'),
                leading: const Icon(Icons.tune_rounded),
                title: Text(loc.gameManagement),
                children: [
                  AdaptiveButtonBar(
                    children: [
                      if (_supportsQuestionBank &&
                          _showQuestionManagementActions) ...[
                        OutlinedButton.icon(
                          icon: const Icon(Icons.add),
                          label: AdaptiveButtonLabel(loc.addQuestion),
                          onPressed:
                              selectedGameName == null ||
                                  (!_isSocialGame && selectedGameItem == null)
                              ? null
                              : () => _openQuestions(create: true),
                        ),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.list_alt),
                          label: AdaptiveButtonLabel(loc.myQuestions),
                          onPressed: selectedGameName == null
                              ? null
                              : () => _openQuestions(create: false),
                        ),
                      ],
                      if (_canCreateCloudLevel)
                        OutlinedButton.icon(
                          onPressed: _showCreateGameLevel,
                          icon: const Icon(Icons.add),
                          label: Text('${loc.add} ${loc.gameLevel}'),
                        ),
                    ],
                  ),
                ],
              ),
            const Divider(),
            if (_progressController.loadError != null)
              WidgetsLoadError(onRetry: _loadUserProgress),
            if (isLoadingProgress && userProgress.isNotEmpty)
              LinearProgressIndicator(
                key: const ValueKey('game-progress-refreshing'),
                semanticsLabel: loc.refreshList,
              ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: isLoadingProgress && userProgress.isEmpty
                  ? const Center(
                      key: ValueKey('loading'),
                      child: CircularProgressIndicator(),
                    )
                  : userProgress.isEmpty &&
                        _progressController.loadError != null
                  ? const SizedBox.shrink(key: ValueKey('failed'))
                  : userProgress.isEmpty &&
                        !hasMoreProgress &&
                        !isLoadingMoreProgress
                  ? Center(
                      key: const ValueKey('empty'),
                      child: Text(loc.gameNoRecords),
                    )
                  : ListView.builder(
                      key: ValueKey('$selectedCategory|$selectedGameName'),
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemExtent: 72,
                      cacheExtent: 240,
                      addAutomaticKeepAlives: false,
                      itemCount: userProgress.length + 1,
                      itemBuilder: (context, index) {
                        if (index == userProgress.length) {
                          return WidgetsLoadMore(
                            hasMore: hasMoreProgress,
                            loading: isLoadingMoreProgress,
                            count: userProgress.length,
                            error: _progressController.loadMoreError,
                            enabled:
                                !isLoadingProgress &&
                                _progressController.loadError == null,
                            scope: (selectedCategory, selectedGameName),
                            onLoadMore: _progressController.loadMore,
                          );
                        }
                        final item = userProgress[index];
                        final formattedDate = item.createdAt != null
                            ? (item.createdAt!.year == now.year
                                      ? currentYearDateFormat
                                      : previousYearDateFormat)
                                  .format(item.createdAt!)
                            : '';
                        // 判斷第一筆，設定文字顏色
                        final textColor = index == 0
                            ? colorScheme.primary
                            : colorScheme.onSurface;
                        final textBold = index == 0
                            ? FontWeight.bold
                            : FontWeight.normal;
                        return ListTile(
                          leading: index == 0
                              ? Icon(
                                  Icons.emoji_events_outlined,
                                  color: colorScheme.primary,
                                )
                              : null,
                          title: Text(
                            formattedDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontWeight: textBold,
                            ),
                          ),
                          subtitle: Text(
                            '${loc.gameLevel} ${item.level}  '
                            '${loc.gameScore}: ${item.score}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: item.isPass == true
                              ? Tooltip(
                                  message: loc.statusCompleted,
                                  child: Icon(
                                    Icons.check_circle,
                                    color: colorScheme.primary,
                                  ),
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameProgressOverview extends StatelessWidget {
  const _GameProgressOverview({
    required this.passedLevels,
    required this.totalLevels,
    required this.recentBestScore,
    required this.recentAttempts,
    required this.recentPassed,
    required this.isLoading,
  });

  final int passedLevels;
  final int totalLevels;
  final num? recentBestScore;
  final int recentAttempts;
  final int recentPassed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final progress = totalLevels == 0 ? 0.0 : passedLevels / totalLevels;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.secondaryContainer.withValues(alpha: 0.72),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_outlined, color: colors.primary),
                Gaps.w8,
                Expanded(
                  child: Text(
                    loc.gameProgressSummary(passedLevels, totalLevels),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (recentBestScore != null)
                  Text(
                    loc.gameRecentBestScore(
                      NumberFormat('#,##0.##').format(recentBestScore),
                    ),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                if (recentAttempts > 0) ...[
                  Gaps.w8,
                  Tooltip(
                    message: loc.gameRecentPracticeSummary(
                      recentAttempts,
                      recentPassed,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.history_toggle_off, size: 17),
                        Gaps.w8,
                        Text(
                          '$recentPassed/$recentAttempts',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            Gaps.h8,
            if (isLoading)
              const LinearProgressIndicator()
            else
              LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                borderRadius: BorderRadius.circular(99),
              ),
          ],
        ),
      ),
    );
  }
}
