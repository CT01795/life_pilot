import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  testWidgets('device help keeps the draft and omits unavailable controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var pauses = 0;
    var resumes = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: AppBar(
            actions: [
              GameHelpButton(
                kind: GameHelpKind.translation,
                speech: GameHelpSpeech.deviceUnavailable,
                pause: () {
                  pauses++;
                  return () => resumes++;
                },
              ),
            ],
          ),
          body: const TextField(),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Original answer');
    await tester.tap(find.byTooltip(loc.gameInstructions));
    await tester.pumpAndSettle();
    expect(find.text(loc.gameHelpGoal), findsOneWidget);
    expect(find.text(loc.gameInstructionsTranslation), findsOneWidget);
    expect(find.text(loc.checkOption), findsOneWidget);
    expect(find.text(loc.startSpeaking), findsNothing);
    expect(find.text(loc.gameHelpNoDeviceVoice), findsOneWidget);
    expect(find.text(loc.gameHelpRead), findsNothing);
    expect(pauses, 1);
    await tester.tap(find.text(loc.close));
    await tester.pumpAndSettle();
    expect(find.text('Original answer'), findsOneWidget);
    expect(resumes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the game scope removes help without popping sign in', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final navigator = GlobalKey<NavigatorState>();
    var resumes = 0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => WidgetsRouteScope(
                  changes: active,
                  isCurrent: () => active.value,
                  child: Scaffold(
                    body: GameHelpButton(
                      kind: GameHelpKind.marioTranslation,
                      speech: GameHelpSpeech.deviceAvailable,
                      pause: () =>
                          () => resumes++,
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('Open game'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open game'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(loc.gameInstructions));
    await tester.pumpAndSettle();
    expect(find.text(loc.gameInstructionsMarioTranslation), findsOneWidget);
    navigator.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Sign in'))),
    );
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(
      find.text(loc.gameInstructionsMarioTranslation, skipOffstage: false),
      findsNothing,
    );
    expect(resumes, 0);
  });
}
