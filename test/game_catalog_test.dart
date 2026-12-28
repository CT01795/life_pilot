import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_list.dart';
import 'package:life_pilot/game/model_game_catalog.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_level_picker.dart';
import 'package:life_pilot/game/model_game_resume.dart';
import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/page_game_list.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Operator extends ControllerAuth {
  @override
  String get currentAccount => AuthConstants.systemEventOwnerEmail;

  @override
  DataStorageLocation preferredStorage = DataStorageLocation.cloud;
}

ModelGameItem _game(String type, String name, int level, [String? id]) =>
    ModelGameItem(
      id: id ?? '$type|$name|$level',
      gameType: type,
      gameName: name,
      level: level,
    );

class _Service extends ServiceGame {
  int cloudLevelWrites = 0;
  int bankReads = 0;

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    required String questionBank,
  }) async {
    bankReads++;
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: 0,
      hasLocalBank: questionBank == 'my' ? true : null,
    );
  }

  @override
  Future<void> createGameLevel({
    required String gameType,
    required String gameName,
    required int level,
  }) async {
    cloudLevelWrites++;
  }

  int loads = 0;
  int historyLoads = 0;
  bool fail = false;
  bool progressFails = false;
  int highestPassedLevel = 0;
  List<ModelGameUser> history = [];
  Completer<GameProgressWindow>? pendingHistory;
  List<ModelGameItem> games = [];
  Completer<List<ModelGameItem>>? pending;
  final forcedReads = <bool>[];
  void Function()? onFetch;
  @override
  Future<GameProgressWindow> fetchUserProgressWindow({
    required String userName,
    required String gameType,
    required String gameName,
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) async {
    historyLoads++;
    if (pendingHistory case final read?) return read.future;
    if (progressFails) throw StateError('progress unavailable');
    return GameProgressWindow(
      rows: history,
      highestPassedLevel: highestPassedLevel,
      nextDate: null,
    );
  }

  @override
  Future<List<ModelGameItem>> fetchGames({bool force = false}) async {
    loads++;
    forcedReads.add(force);
    onFetch?.call();
    if (pending != null) return pending!.future;
    if (fail) throw StateError('unavailable');
    return games;
  }
}

class _SyncFailure extends ServiceGame {
  @override
  Future<List<ModelGameItem>> fetchGames({bool force = false}) =>
      throw StateError('sync failure');
}

class _Auth extends ControllerAuth {
  @override
  String get currentAccount => 'user@example.com';
  @override
  bool get storesNewDataLocally => false;
  @override
  bool get accountVerificationBlocked => false;
}

Widget _app(_Service service, _Auth auth) =>
    ChangeNotifierProvider<ControllerAuth>.value(
      value: auth,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PageGameList(service: service),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'picker uses existing progress and bank checks without reading again',
    () async {
      final service = _Service();
      final controller = ControllerGameList(serviceGame: service);
      addTearDown(controller.dispose);
      final games = [
        _game('Language', 'Translation', 1),
        _game('Language', 'Translation', 2),
        _game('Language', 'Translation', 3),
      ];
      GameLevelPickerData picker(String bank) => controller.levelPickerData(
        games: games,
        bank: bank,
        deviceOnly: bank == 'my',
        selected: 2,
        unlockedMaxLevel: 2,
        passedLevels: const {},
        progressLoading: false,
        resume: gameResumeFor(games.first, bank == 'my' ? 'my' : 'admin'),
      );
      expect(picker('my').levels[1].bankState, GameLevelBankState.unchecked);
      expect(service.bankReads, 0);
      expect(
        await controller.checkBank(gameResumeFor(games[1], 'my')),
        GameBankIssue.empty,
      );
      final local = picker('my');
      expect(local.levels[0].passed, isTrue);
      expect(local.levels[1].bankState, GameLevelBankState.empty);
      expect(local.levels[2].unlocked, isFalse);
      final personal = picker('mine');
      expect(personal.levels[1].bankState, GameLevelBankState.unchecked);
      expect(personal.bank, GameLevelBank.personal);
      expect(personal.lastPlayed, (level: 1, bank: GameLevelBank.admin));
      expect(service.bankReads, 1);
    },
  );
  test(
    'cloud level creation rechecks storage and the original scope',
    () async {
      final auth = _Operator();
      final service = _Service();
      final controller = ControllerGameList(serviceGame: service);
      addTearDown(auth.dispose);
      addTearDown(controller.dispose);
      Future<void> create({required bool current, bool deviceOnly = false}) =>
          controller.createCloudLevel(
            auth: auth,
            deviceOnly: deviceOnly,
            isCurrent: () => current,
            gameType: 'Matching Game',
            gameName: 'Game',
            level: 2,
          );
      expect(controller.canCreateCloudLevel(auth, deviceOnly: false), isTrue);
      await expectLater(create(current: false), throwsStateError);
      await expectLater(
        create(current: true, deviceOnly: true),
        throwsStateError,
      );
      auth.preferredStorage = DataStorageLocation.local;
      expect(controller.canCreateCloudLevel(auth, deviceOnly: false), isFalse);
      await expectLater(create(current: true), throwsStateError);
      expect(service.cloudLevelWrites, 0);
      auth.preferredStorage = DataStorageLocation.cloud;
      await create(current: true);
      expect(service.cloudLevelWrites, 1);
    },
  );

  testWidgets('same-game refresh keeps existing progress visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = _Service()
      ..games = [_game('Language', 'Translation', 1)]
      ..history = [ModelGameUser(id: 'prior', level: 1, score: 77)];
    final auth = _Auth();
    addTearDown(auth.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(_app(service, auth));
    await tester.pumpAndSettle();
    final row = find.textContaining('${loc.gameScore}: 77');
    expect(row, findsOneWidget);
    final pending = service.pendingHistory = Completer<GameProgressWindow>();
    await tester.tap(find.byTooltip(loc.refreshList));
    await tester.pump();
    await tester.pump();
    expect(service.historyLoads, 2);
    expect(row, findsOneWidget);
    expect(
      find.byKey(const ValueKey('game-progress-refreshing')),
      findsOneWidget,
    );
    pending.completeError(StateError('could not refresh progress'));
    await tester.pumpAndSettle();
    expect(row, findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, loc.retry), findsOneWidget);
  });

  testWidgets(
    'progress failure shows retry and not the successful empty state',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _Service()
        ..games = [
          _game('Language', 'Translation', 1),
          _game('Language', 'Translation', 2),
        ]
        ..progressFails = true;
      final auth = _Auth();
      addTearDown(auth.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(_app(service, auth));
      await tester.pumpAndSettle();
      expect(find.text(loc.gameNoRecords), findsNothing);
      final retry = find.widgetWithText(OutlinedButton, loc.retry);
      expect(retry, findsOneWidget);
      service.progressFails = false;
      service.highestPassedLevel = 1;
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(service.historyLoads, 2);
      expect(service.loads, 1);
      expect(retry, findsNothing);
      expect(find.text(loc.gameNoRecords), findsOneWidget);
      final originalLevel = find.text('${loc.gameLevel} 1');
      expect(originalLevel, findsOneWidget);
    },
  );

  test('catalog refresh supersedes an active read and coalesces', () async {
    final service = _Service();
    final old = service.pending = Completer<List<ModelGameItem>>();
    final controller = ControllerGameList(serviceGame: service);
    addTearDown(controller.dispose);
    final initial = controller.loadGames();
    final refresh = controller.loadGames(force: true);
    expect(controller.loadGames(force: true), same(refresh));
    expect(service.forcedReads, [false]);
    final fresh = service.pending = Completer<List<ModelGameItem>>();
    old.complete([_game('type', 'old', 1)]);
    await initial;
    await Future<void>.delayed(Duration.zero);
    expect(controller.hasCatalog, isFalse);
    expect(service.forcedReads, [false, true]);
    fresh.complete([_game('type', 'fresh', 2)]);
    await refresh;
    expect(controller.hasCatalog, isTrue);
    expect(controller.resolveCatalogSelection()?.gameName, 'fresh');
  });

  test('catalog preserves service category/name/level order', () {
    final rows = [
      _game('B', 'Second', 3),
      _game('A', 'First', 1),
      _game('B', 'Second', 1),
      _game('B', 'Other', 2),
    ];
    final catalog = ModelGameCatalog(rows);
    expect(catalog.gamesByCategory.keys, ['B', 'A']);
    expect(catalog.gamesByCategory['B']!.keys, ['Second', 'Other']);
    expect(catalog.gamesByCategory['B']!['Second']!.map((g) => g.level), [
      3,
      1,
    ]);
    expect(catalog.resolveSelection(), same(rows.first));
  });

  test(
    'catalog containers are immutable and do not retain the source list',
    () {
      final rows = [_game('A', 'Game', 1)];
      final catalog = ModelGameCatalog(rows);
      rows.clear();
      expect(catalog.resolveSelection(), isNotNull);
      expect(() => catalog.gamesByCategory.clear(), throwsUnsupportedError);
      expect(
        () => catalog.gamesByCategory['A']!.clear(),
        throwsUnsupportedError,
      );
      expect(
        () => catalog.gamesByCategory['A']!['Game']!.clear(),
        throwsUnsupportedError,
      );
    },
  );

  test(
    'level index preserves first duplicate and the original fallback rule',
    () {
      final first = _game('A', 'Game', 1, 'first');
      final catalog = ModelGameCatalog([
        first,
        _game('A', 'Game', 1, 'duplicate'),
        _game('A', 'Game', 2, 'second'),
      ]);
      expect(
        catalog.findGame(gameType: 'A', gameName: 'Game', level: 1),
        same(first),
      );
      expect(
        catalog.findGame(gameType: 'A', gameName: 'Game', level: 2)!.id,
        'second',
      );
      expect(
        catalog.findGame(gameType: 'A', gameName: 'Game', level: 99),
        same(first),
      );
      expect(
        catalog.findGame(gameType: 'missing', gameName: 'Game', level: 1),
        isNull,
      );
      expect(catalog.findGame(gameType: 'A', gameName: 'Game'), isNull);
    },
  );

  test('empty catalog safely exposes no first game', () {
    final catalog = ModelGameCatalog([]);
    expect(catalog.gamesByCategory, isEmpty);
    expect(catalog.isEmpty, isTrue);
    expect(catalog.resolveSelection(), isNull);
    expect(catalog.findGame(gameType: 'A', gameName: 'Game', level: 1), isNull);
  });

  test(
    'concurrent catalog loads share one future and one service call',
    () async {
      final service = _Service()..pending = Completer<List<ModelGameItem>>();
      final controller = ControllerGameList(serviceGame: service);
      final first = controller.loadGames();
      final second = controller.loadGames();
      expect(identical(first, second), isTrue);
      expect(service.loads, 1);
      expect(controller.isLoading, isTrue);
      service.pending!.complete([_game('A', 'Game', 1)]);
      await Future.wait([first, second]);
      expect(controller.gamesByCategory.keys, ['A']);
      expect(controller.isLoading, isFalse);
      controller.dispose();
    },
  );

  test('refresh failure preserves snapshot and retry replaces it', () async {
    final service = _Service()..games = [_game('A', 'Old', 1)];
    final controller = ControllerGameList(serviceGame: service);
    await controller.loadGames();
    final snapshot = controller.gamesByCategory;
    service.fail = true;
    await expectLater(controller.loadGames(), throwsStateError);
    expect(controller.gamesByCategory, same(snapshot));
    expect(controller.loadError, isA<StateError>());
    expect(controller.isLoading, isFalse);
    service.fail = false;
    service.games = [_game('B', 'New', 1)];
    await controller.loadGames();
    expect(controller.loadError, isNull);
    expect(controller.gamesByCategory.keys, ['B']);
    expect(service.loads, 3);
    controller.dispose();
  });

  for (final duringFetch in [true, false]) {
    test(
      'reentrant catalog read shares request (service callback: $duringFetch)',
      () async {
        final service = _Service()..pending = Completer<List<ModelGameItem>>();
        final controller = ControllerGameList(serviceGame: service);
        Future<void>? reentrant;
        void join() {
          reentrant ??= controller.loadGames();
        }

        if (duringFetch) {
          service.onFetch = join;
        } else {
          controller.addListener(join);
        }
        final first = controller.loadGames();
        expect(reentrant, same(first));
        expect(service.loads, 1);
        service.pending!.complete([_game('A', 'Game', 1)]);
        await first;
        expect(controller.gamesByCategory.keys, ['A']);
        expect(controller.isLoading, isFalse);
        controller.dispose();
      },
    );
  }

  test(
    'synchronous service error releases loading and permits retry',
    () async {
      final controller = ControllerGameList(serviceGame: _SyncFailure());
      await expectLater(controller.loadGames(), throwsStateError);
      expect(controller.isLoading, isFalse);
      await expectLater(controller.loadGames(), throwsStateError);
      controller.dispose();
    },
  );

  test(
    'late load after disposal does not replace the catalog or notify',
    () async {
      final service = _Service()..pending = Completer<List<ModelGameItem>>();
      final controller = ControllerGameList(serviceGame: service);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final load = controller.loadGames();
      controller.dispose();
      service.pending!.complete([_game('A', 'Game', 1)]);
      await load;
      expect(controller.gamesByCategory.keys, isEmpty);
      expect(notifications, 1);
      await controller.loadGames();
      expect(service.loads, 1);
    },
  );

  testWidgets(
    'game page renders a successful empty catalog without progress queries',
    (tester) async {
      final service = _Service();
      final auth = _Auth();
      await tester.pumpWidget(_app(service, auth));
      await tester.pumpAndSettle();
      final loc = AppLocalizations.of(
        tester.element(find.byType(PageGameList)),
      )!;
      expect(find.text(loc.noData), findsOneWidget);
      expect(service.historyLoads, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      auth.dispose();
    },
  );

  testWidgets('game page retry resolves the error and loads paged history', (
    tester,
  ) async {
    final service = _Service()..fail = true;
    final auth = _Auth();
    await tester.pumpWidget(_app(service, auth));
    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(tester.element(find.byType(PageGameList)))!;
    expect(find.text(loc.retry), findsOneWidget);
    service.fail = false;
    service.games = [_game('Practice', 'Grammar', 1)];
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(find.text(loc.retry), findsNothing);
    expect(service.loads, 2);
    expect(service.forcedReads, [false, true]);
    expect(service.historyLoads, 1);
    expect(find.byType(DropdownButtonFormField<String>), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    auth.dispose();
  });

  testWidgets(
    'catalog refresh failure and retry preserve the selected game and level',
    (tester) async {
      final service = _Service()
        ..games = [
          ...[1, 2].map((level) => _game('Language', 'Translation', level)),
        ]
        ..highestPassedLevel = 1;
      final auth = _Auth();
      addTearDown(auth.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(_app(service, auth));
      await tester.pumpAndSettle();
      final level = find.text('${loc.gameLevel} 2');
      expect(level, findsOneWidget);
      final pending = service.pending = Completer<List<ModelGameItem>>();
      await tester.tap(find.byTooltip(loc.refreshList));
      await tester.pump();
      expect(level, findsOneWidget);
      pending.completeError(StateError('network'));
      await tester.pumpAndSettle();
      expect(level, findsOneWidget);

      service.pending = null;
      service.games = [_game('Language', 'Grammar', 1), ...service.games];
      await tester.tap(find.text(loc.retry));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(DropdownButtonFormField<String>).at(1),
          matching: find.text('Translation'),
        ),
        findsOneWidget,
      );
      expect(level, findsOneWidget);
    },
  );

  testWidgets(
    'leaving game page before response does not notify a disposed view',
    (tester) async {
      final service = _Service()..pending = Completer<List<ModelGameItem>>();
      final auth = _Auth();
      await tester.pumpWidget(_app(service, auth));
      await tester.pumpWidget(const SizedBox.shrink());
      service.pending!.complete([_game('A', 'Game', 1)]);
      await tester.pump();
      expect(service.historyLoads, 0);
      expect(tester.takeException(), isNull);
      auth.dispose();
    },
  );
}
