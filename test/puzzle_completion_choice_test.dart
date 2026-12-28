import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:provider/provider.dart';

class _Questions extends ServiceGame {
  _Questions(this.count);
  final int count;
  bool failOnce = false;
  final requests = <(String, int, String)>[];

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    required String questionBank,
  }) async {
    requests.add((gameName, level, questionBank));
    if (failOnce) {
      failOnce = false;
      throw StateError('read failed');
    }
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: count,
    );
  }
}

class _Auth extends ControllerAuth {
  var storage = DataStorageLocation.cloud;
  @override
  String get currentAccount => 'user@example.com';
  @override
  bool get accountVerificationBlocked => false;
  @override
  DataStorageLocation get preferredStorage => storage;
  void switchStorage() {
    storage = DataStorageLocation.local;
    notifyListeners();
  }
}

void main() {
  for (final (count, changeScope, retry) in [
    (0, false, false),
    (3, false, false),
    (3, true, false),
    (3, false, true),
  ]) {
    testWidgets(
      'online bonus: questions=$count, scope changes=$changeScope, retry=$retry',
      (tester) async {
        final service = _Questions(count)..failOnce = retry;
        final loc = lookupAppLocalizations(const Locale('en'));
        final results = <bool?>[];
        final auth = changeScope ? _Auth() : null;
        if (auth != null) addTearDown(auth.dispose);
        final navigator = GlobalKey<NavigatorState>();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider<ServiceGame>.value(value: service),
              if (auth != null)
                ChangeNotifierProvider<ControllerAuth>.value(value: auth),
            ],
            child: MaterialApp(
              navigatorKey: navigator,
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
                                gameName: 'Puzzle',
                                result: (score: 75, passed: true),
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
        expect(find.text(loc.gameScoreValue(75)), findsOneWidget);
        if (retry) {
          expect(find.text(loc.gameBankReadFailed), findsOneWidget);
          expect(results, isEmpty);
          await tester.tap(find.text(loc.retry));
          await tester.pumpAndSettle();
          expect(service.requests, [
            ('Translation (CH-EN)', 1, 'admin'),
            ('Translation (CH-EN)', 1, 'admin'),
          ]);
          expect(find.text(loc.gameScoreValue(75)), findsOneWidget);
        }
        if (count == 0) {
          expect(find.text(loc.puzzleChallengePrompt), findsNothing);
        } else {
          expect(find.text(loc.puzzleChallengePrompt), findsOneWidget);
          expect(results, isEmpty);
          if (auth != null) {
            navigator.currentState!.push<void>(
              MaterialPageRoute(
                builder: (_) => const Scaffold(body: Text('Sign in again')),
              ),
            );
            await tester.pumpAndSettle();
            auth.switchStorage();
            await tester.pumpAndSettle();
            expect(
              find.text(loc.puzzleChallengePrompt, skipOffstage: false),
              findsNothing,
            );
            expect(find.text('Sign in again'), findsOneWidget);
            expect(results, isEmpty);
            return;
          }
        }
        await tester.tap(find.text(loc.gameRoundBackToLevels));
        await tester.pumpAndSettle();
        expect(results, [true]);
      },
    );
  }
}
