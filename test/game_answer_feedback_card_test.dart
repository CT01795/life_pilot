import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/widgets_game_answer_feedback.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'inline result keeps the choice and only renders supplied details',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      Future<void> show(bool correct) => tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              children: [
                const Text('Prompt'),
                GameAnswerFeedbackCard(
                  feedback: (
                    correct: correct,
                    selectedAnswer: 'My choice',
                    referenceAnswer: correct ? null : 'Other choice',
                    explanation: correct ? ' ' : 'Existing feedback',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await show(false);
      expect(find.text(loc.gameAnswerIncorrect), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.text(loc.gameAnswerSelected('My choice')), findsOneWidget);
      expect(find.text('${loc.correctAnswer}: Other choice'), findsOneWidget);
      expect(find.text('${loc.feedback}: Existing feedback'), findsOneWidget);
      expect(find.text('Prompt'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await show(true);
      expect(find.text(loc.gameAnswerCorrect), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
      expect(find.text(loc.gameAnswerSelected('My choice')), findsOneWidget);
      expect(find.textContaining('${loc.feedback}:'), findsNothing);
      expect(find.textContaining('${loc.correctAnswer}:'), findsNothing);
    },
  );
}
