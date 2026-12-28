import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> _openGame(
  WidgetTester tester, {
  GlobalKey<NavigatorState>? navigator,
  ValueNotifier<bool>? active,
  List<bool?>? results,
}) async {
  var score = 7;
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => WidgetsRouteScope(
                    changes: active ?? const AlwaysStoppedAnimation(true),
                    isCurrent: () => active?.value ?? true,
                    child: GameExitGuard(
                      identity: (
                        gameName: 'Puzzle night',
                        gameId: 'puzzle',
                        level: 3,
                        bank: null,
                      ),
                      child: GameExitDetails(
                        readScore: () => score,
                        child: Builder(
                          builder: (context) => Scaffold(
                            body: Column(
                              children: [
                                const TextField(),
                                TextButton(
                                  onPressed: () {
                                    score = 12;
                                    Navigator.maybePop(context);
                                  },
                                  child: const Text('Back from game'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Round finished'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.maybePop(context, false),
                                  child: const Text('Leave failed launch'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              results?.add(result);
            },
            child: const Text('Open game'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open game'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('confirm leaves game and returns to previous page', (
    tester,
  ) async {
    final results = <bool?>[];
    await _openGame(tester, results: results);
    await tester.tap(find.text('Back from game'));
    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(tester.element(find.byType(AlertDialog)))!;
    expect(find.text('Puzzle night'), findsOneWidget);
    expect(find.text('${loc.gameLevel} 3'), findsOneWidget);
    expect(find.text(loc.gameExitRoundScore(12)), findsOneWidget);
    expect(find.text(loc.gameExitRestartNotice), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, loc.gameExitKeepPlaying),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, loc.gameExitLeave));
    await tester.pumpAndSettle();
    expect(find.text('Open game'), findsOneWidget);
    expect(find.text('Back from game'), findsNothing);
    expect(results, [true]);
  });
  testWidgets('cancel keeps game and a later confirm still leaves', (
    tester,
  ) async {
    await _openGame(tester);
    await tester.enterText(find.byType(TextField), 'Current answer');
    await tester.tap(find.text('Back from game'));
    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(tester.element(find.byType(AlertDialog)))!;
    await tester.tap(
      find.widgetWithText(FilledButton, loc.gameExitKeepPlaying),
    );
    await tester.pumpAndSettle();
    expect(find.text('Back from game'), findsOneWidget);
    expect(find.text('Current answer'), findsOneWidget);
    await tester.tap(find.text('Back from game'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, loc.gameExitLeave));
    await tester.pumpAndSettle();
    expect(find.text('Open game'), findsOneWidget);
  });

  testWidgets('invalidating the round closes only the old routes', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    final active = ValueNotifier(true);
    final results = <bool?>[];
    addTearDown(active.dispose);
    await _openGame(
      tester,
      navigator: navigator,
      active: active,
      results: results,
    );
    await tester.tap(find.text('Back from game'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    navigator.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Sign in'))),
    );
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(find.text('Back from game', skipOffstage: false), findsNothing);
    expect(results, [null]);
  });

  testWidgets('normal round completion needs no confirmation', (tester) async {
    final results = <bool?>[];
    await _openGame(tester, results: results);
    await tester.tap(find.text('Round finished'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Open game'), findsOneWidget);
    expect(results, [true]);
  });

  testWidgets('leaving a failed launch does not request a progress refresh', (
    tester,
  ) async {
    final results = <bool?>[];
    await _openGame(tester, results: results);
    await tester.tap(find.text('Leave failed launch'));
    await tester.pumpAndSettle();
    final loc = AppLocalizations.of(tester.element(find.byType(AlertDialog)))!;
    await tester.tap(find.text(loc.gameExitLeave));
    await tester.pumpAndSettle();
    expect(results, [false]);
  });
}
