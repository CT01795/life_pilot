import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'practice feedback replays the same launch and returns to levels',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      const identity = (
        gameName: 'Translation',
        gameId: '${gamePracticeIdPrefix}same-game',
        level: 2,
        bank: 'my',
      );
      final roundKeys = <BuildContext>{};
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => GameRoundStage(
                    identity: identity,
                    builder: (context) {
                      roundKeys.add(context);
                      return const GameRoundSettlement(
                        result: (score: 40, passed: false),
                        fallback: identity,
                      );
                    },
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
      expect(find.text(loc.gameRoundPracticeOnly), findsOneWidget);
      expect(find.text(loc.gameRoundTryAgain), findsOneWidget);
      expect(find.text(loc.gameScoreValue(40)), findsOneWidget);
      expect(find.textContaining(loc.myQuestionBank), findsOneWidget);
      expect(find.text('${loc.gameLevel} 2'), findsOneWidget);
      expect(roundKeys, hasLength(1));
      await tester.tap(find.text(loc.replayGameLevel));
      await tester.pumpAndSettle();
      expect(roundKeys, hasLength(2));
      expect(find.textContaining(loc.myQuestionBank), findsOneWidget);
      expect(find.text('${loc.gameLevel} 2'), findsOneWidget);
      await tester.tap(find.text(loc.gameRoundBackToLevels));
      await tester.pumpAndSettle();
      expect(find.text('Open game'), findsOneWidget);
    },
  );
}
