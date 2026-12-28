import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_puzzle_challenge.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/service_game.dart';

class _Questions extends ServiceGame {
  final checks = <(String, int, String)>[];
  int count = 3;
  bool failRead = false;
  void Function()? beforeResponse;

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    required String questionBank,
  }) async {
    checks.add((gameName, level, questionBank));
    beforeResponse?.call();
    if (failRead) throw StateError('unavailable');
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: count,
    );
  }
}

void main() {
  test(
    'device challenge uses the checked personal bank and practice ID',
    () async {
      final service = _Questions();
      var current = true;
      Future<PuzzleChallengeLaunch?> prepare(
        PuzzleChallenge challenge, {
        String id = 'puzzle',
      }) => ControllerPuzzleChallenge.prepareLaunch(
        service: service,
        deviceOnly: true,
        gameId: id,
        challenge: challenge,
        isCurrent: () => current,
      );
      expect(await prepare(PuzzleChallenge.speaking), isNull);
      expect(
        await prepare(
          PuzzleChallenge.grammar,
          id: puzzlePracticeGameId('puzzle'),
        ),
        isNull,
      );
      expect(service.checks, isEmpty);
      final launch = (await prepare(PuzzleChallenge.translation))!;
      expect(service.checks.single, (
        'Translation (CH-EN)',
        1,
        launch.questionBank,
      ));
      expect(launch.questionBank, 'my');
      expect(launch.gameId, puzzlePracticeGameId('puzzle'));
      expect(launch.level, -1);
      service.count = 2;
      expect(await prepare(PuzzleChallenge.translation), isNull);
      service.count = 3;
      service.failRead = true;
      await expectLater(prepare(PuzzleChallenge.translation), throwsStateError);
      service.failRead = false;
      service.beforeResponse = () => current = false;
      expect(await prepare(PuzzleChallenge.translation), isNull);
    },
  );

  test(
    'cloud keeps the admin bank, and practice never attempts a score write',
    () async {
      final service = _Questions();
      final launch = (await ControllerPuzzleChallenge.prepareLaunch(
        service: service,
        deviceOnly: false,
        gameId: 'puzzle',
        challenge: PuzzleChallenge.speaking,
        isCurrent: () => true,
      ))!;
      expect(service.checks.single, ('Speaking', 1, launch.questionBank));
      expect(launch.questionBank, 'admin');
      expect(launch.gameId, 'puzzle');
      // No Supabase instance or device database exists in this test.
      await service.saveUserGameScore(
        newUserName: 'local',
        newScore: 99,
        newGameId: puzzlePracticeGameId('puzzle'),
      );
    },
  );
}
