import 'package:life_pilot/game/translation/model_game_translation.dart';

class OfflineTranslationQuestionUnavailable implements Exception {
  const OfflineTranslationQuestionUnavailable();
}

abstract interface class TranslationGameSource {
  Future<ModelGameTranslation> fetchTranslationQuestion(
    String userName,
    int level,
    String gameName, {
    String questionBank = 'admin',
  });
  Future<Set<String>> getSynonyms(String question);
  Future<void> submitTranslationAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  });
  Future<void> saveUserGameScore({
    required String newUserName,
    required double newScore,
    required String? newGameId,
    bool? newIsPass,
  });
}
