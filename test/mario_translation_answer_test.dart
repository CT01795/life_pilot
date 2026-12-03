import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/mario_translation/controller_game_mario_translation.dart';
import 'package:life_pilot/game/mario_translation/model_game_mario_translation.dart';
import 'package:life_pilot/game/service_game.dart';

class _Service extends ServiceGame {
  int synonymReads = 0;
  final submitted = <bool>[];
  final scores = <double>[];

  @override
  Future<void> saveUserGameScore({
    required String newUserName,
    required double newScore,
    required String? newGameId,
    bool? newIsPass,
  }) async => scores.add(newScore);

  @override
  Future<Set<String>> getSynonyms(String question) async {
    synonymReads++;
    expect(question, 'house');
    return {'dwelling'};
  }

  @override
  Future<void> submitTranslationAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    submitted.add(isRightAnswer);
  }
}

void main() {
  test(
    'Mario saves a completed short round once through its injected service',
    () async {
      final service = _Service();
      final controller =
          ControllerGameMarioTranslation(
              userName: 'owner',
              service: service,
              gameId: 'local-level',
              gameLevel: 1,
              maxQuestions: 1,
              audioEnabled: false,
            )
            ..currentQuestion = ModelGameMarioTranslation(
              questionId: 'one',
              question: 'House',
              options: [],
              correctAnswer: 'home',
            );
      addTearDown(controller.dispose);
      expect(await controller.answer('home'), isTrue);
      expect(controller.isFinished, isTrue);
      await controller.loadNextQuestion();
      expect(service.scores, [4]);
    },
  );

  test(
    'Mario skips synonyms for exact answers and reuses alternatives',
    () async {
      final service = _Service();
      final controller =
          ControllerGameMarioTranslation(
              userName: 'owner',
              service: service,
              gameId: 'game',
              gameLevel: 1,
              maxQuestions: 10,
            )
            ..currentQuestion = ModelGameMarioTranslation(
              questionId: 'one',
              question: 'House',
              options: [],
              correctAnswer: 'home',
            );
      addTearDown(controller.dispose);

      expect(await controller.answer('HOME'), isTrue);
      expect(service.synonymReads, 0);
      expect(await controller.answer('dwelling'), isTrue);
      expect(await controller.answer('school'), isFalse);
      expect(service.synonymReads, 1);
      expect(service.submitted, [true, true, false]);
    },
  );
}
