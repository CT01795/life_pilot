import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class _Questions extends ServiceGame {
  _Questions(this.count);
  final int count;
  final requests = <(String, int, String)>[];

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    required String questionBank,
  }) async {
    requests.add((gameName, level, questionBank));
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: count,
    );
  }
}

void main() {
  for (final count in [0, 3]) {
    testWidgets('online bonus preserves the win with $count questions', (
      tester,
    ) async {
      final service = _Questions(count);
      final loc = lookupAppLocalizations(const Locale('en'));
      final results = <bool?>[];
      await tester.pumpWidget(
        Provider<ServiceGame>.value(
          value: service,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async => results.add(
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (puzzle) => Scaffold(
                          body: TextButton(
                            onPressed: () => finishPuzzleRound(
                              puzzle,
                              gameId: 'puzzle',
                              level: 3,
                              offline: null,
                            ),
                            child: const Text('Win'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open puzzle'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open puzzle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Win'));
      await tester.pumpAndSettle();
      expect(service.requests, [('Translation (CH-EN)', 1, 'admin')]);
      if (count == 0) {
        expect(find.byType(AlertDialog), findsNothing);
      } else {
        expect(find.text(loc.puzzleChallengePrompt), findsOneWidget);
        expect(results, isEmpty);
        await tester.tap(find.text(loc.back));
        await tester.pumpAndSettle();
      }
      expect(results, [true]);
    });
  }
}
