import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_launch.dart';
import 'package:life_pilot/game/widgets_game_level_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  for (final invalidation in ['none', 'scope', 'levels']) {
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
                    levels: const [1, 2, 3],
                    selected: 1,
                    unlockedMaxLevel: unlocked,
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
      final label = lookupAppLocalizations(const Locale('en')).gameLevel;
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
      }
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(picked, invalidation == 'none' ? 2 : null);
    });
  }

  test('preflight is valid only for the captured bank, level and session', () {
    final controller = ControllerGameLaunch();
    const initial = (id: 'game', level: 1, bank: 'admin');
    GameLaunchSelection? current = initial;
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
