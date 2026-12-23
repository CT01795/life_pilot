import 'package:life_pilot/game/game_question_source_rules.dart';

/// Result shared by all question-bank sources, independent of data loading.
class QuestionBankAvailability {
  const QuestionBankAvailability({
    required this.questionCount,
    required this.canPlay,
    required this.requiresThreeInGroup,
    this.hasLocalBank,
  });

  factory QuestionBankAvailability.forGame({
    required String gameName,
    required int questionCount,
    bool? hasLocalBank,
  }) {
    final requiresThree = GameQuestionSourceRules.isTranslation(gameName);
    return QuestionBankAvailability(
      questionCount: questionCount,
      canPlay: questionCount >= (requiresThree ? 3 : 1),
      requiresThreeInGroup: requiresThree,
      hasLocalBank: hasLocalBank,
    );
  }

  final int questionCount;
  final bool canPlay;
  final bool? hasLocalBank;

  /// Legacy field name retained for callers; the threshold applies to the
  /// total usable question count, rather than each individual category.
  final bool requiresThreeInGroup;
}
