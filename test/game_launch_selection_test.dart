import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_launch.dart';
import 'package:life_pilot/game/model_game_level_picker.dart';
import 'package:life_pilot/game/widgets_game_level_picker.dart';
import 'package:life_pilot/game/widgets_question_management_navigation.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'question routes retain original account scope including nested editor',
    (tester) async {
      final account = ValueNotifier('old account');
      addTearDown(account.dispose);
      final navigator = GlobalKey<NavigatorState>();
      final flow = ControllerGameLaunch();
      var openings = 0;
      bool? added;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => flow.runQuestionNavigation(() async {
                  openings++;
                  final owner = account.value;
                  added = await openGameQuestionRoute(
                    context,
                    scope: (
                      changes: account,
                      isCurrent: () => account.value == owner,
                    ),
                    child: Scaffold(
                      body: Builder(
                        builder: (list) => TextButton(
                          onPressed: () => openGameQuestionRoute(
                            list,
                            scope: questionManagementScope(list, null),
                            child: const Scaffold(
                              body: Text('Old question editor'),
                            ),
                          ),
                          child: const Text('Edit question'),
                        ),
                      ),
                    ),
                  );
                }),
                child: const Text('Open questions'),
              ),
            ),
          ),
        ),
      );
      final open = tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Open questions'))
          .onPressed!;
      open();
      open();
      await tester.pumpAndSettle();
      expect(openings, 1);
      await tester.tap(find.text('Edit question'));
      await tester.pumpAndSettle();
      expect(find.text('Old question editor'), findsOneWidget);
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Sign in')),
        ),
      );
      account.value = 'new account';
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(
        find.text('Old question editor', skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Edit question', skipOffstage: false), findsNothing);
      expect(added, isNull);
    },
  );

  for (final invalidation in ['none', 'cancel', 'scope', 'levels']) {
    testWidgets('level picker result respects $invalidation', (tester) async {
      final nav = GlobalKey<NavigatorState>();
      final active = ValueNotifier(true);
      final maxLevel = ValueNotifier(2);
      addTearDown(active.dispose);
      addTearDown(maxLevel.dispose);
      int? picked = -1;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  final unlocked = maxLevel.value;
                  picked = await showGameLevelPicker(
                    context,
                    data: (
                      gameName: 'Practice',
                      bank: GameLevelBank.device,
                      selected: 1,
                      lastPlayed: (level: 1, bank: GameLevelBank.device),
                      progressLoading: false,
                      levels: [
                        for (var level = 1; level <= 3; level++)
                          (
                            id: 'practice-$level',
                            level: level,
                            unlocked: level <= unlocked,
                            passed: level == 1,
                            bankState: level == 2
                                ? GameLevelBankState.empty
                                : GameLevelBankState.available,
                          ),
                      ],
                    ),
                    scope: (
                      changes: Listenable.merge([active, maxLevel]),
                      isCurrent: () =>
                          active.value && maxLevel.value == unlocked,
                    ),
                  );
                },
                child: const Text('Open levels'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open levels'));
      await tester.pumpAndSettle();
      final loc = lookupAppLocalizations(const Locale('en'));
      final label = loc.gameLevel;
      expect(find.text('Practice'), findsOneWidget);
      expect(find.textContaining(loc.gameLevelLastPlayed), findsWidgets);
      expect(find.textContaining(loc.gameLevelPassed), findsOneWidget);
      expect(find.textContaining(loc.gameBankNoPlayable), findsOneWidget);
      expect(find.text(loc.gameLevelLocked), findsOneWidget);
      final third = find.widgetWithText(ListTile, '$label 3');
      expect(tester.widget<ListTile>(third).enabled, isFalse);
      if (invalidation == 'scope') {
        nav.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign in')),
          ),
        );
        active.value = false;
        await tester.pumpAndSettle();
        expect(find.text('Sign in'), findsOneWidget);
        nav.currentState!.pop();
      } else if (invalidation == 'levels') {
        maxLevel.value = 1;
      } else {
        await tester.tap(find.text('$label 2'));
        await tester.pumpAndSettle();
        expect(picked, -1);
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.tap(
          find.text(invalidation == 'cancel' ? loc.cancel : loc.confirm),
        );
      }
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(picked, invalidation == 'none' ? 2 : null);
    });
  }

  test('preflight is valid only for the captured bank, level and session', () {
    final controller = ControllerGameLaunch();
    const initial = (id: 'game', level: 1, bank: 'admin');
    ({String id, int level, String bank})? current = initial;
    var active = true;
    bool Function() capture() => controller.capture(
      selection: initial,
      currentSelection: () => current,
      isSessionCurrent: () => active,
    );
    final launch = capture();
    expect(launch(), isTrue);
    current = (id: 'game', level: 1, bank: 'my');
    expect(launch(), isFalse);
    current = (id: 'game', level: 2, bank: 'admin');
    expect(launch(), isFalse);
    controller.selectionChanged();
    current = initial;
    expect(launch(), isFalse);
    final next = capture();
    expect(next(), isTrue);
    active = false;
    expect(next(), isFalse);
  });
}
