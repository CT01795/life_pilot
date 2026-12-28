import 'package:life_pilot/game/game_question_authoring_rules.dart';
import 'package:life_pilot/game/model_question_bank.dart';

enum GameQuestionKind { grammar, sentence, speaking, translation }

typedef GameQuestionPreview = ({
  String prompt,
  String answer,
  List<String> choices,
});

/// Derived previews never write back into the user's text fields.
class GameQuestionDraft {
  const GameQuestionDraft({
    required this.kind,
    required this.questionText,
    required this.answerText,
    required this.group,
    required this.level,
    required this.optionsText,
    required this.isPlural,
  });

  final GameQuestionKind kind;
  final String questionText, answerText, group, optionsText;
  final int level;
  final bool isPlural;

  bool get hasGrammarAnswer => GameQuestionAuthoringRules.grammarAnswerAppears(
    completedQuestion: questionText,
    answer: answerText,
  );

  String get savedPrompt => switch (kind) {
    GameQuestionKind.grammar => GameQuestionAuthoringRules.grammarQuestion(
      completedQuestion: questionText,
      answer: answerText,
      isPlural: isPlural,
    ),
    GameQuestionKind.sentence => GameQuestionAuthoringRules.sentenceQuestion(
      answerText,
    ),
    GameQuestionKind.speaking => answerText,
    GameQuestionKind.translation => questionText,
  };

  String get savedAnswer =>
      kind == GameQuestionKind.grammar ? answerText.trim() : answerText;

  List<String> get grammarOptions {
    final input = isPlural
        ? '${questionText.trim()}, ${answerText.trim()}'
        : optionsText;
    return {
      ...input
          .split(RegExp(r'[,，_\n]'))
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty),
      if (savedAnswer.isNotEmpty) savedAnswer,
    }.toList();
  }

  GameQuestionPreview get preview => (
    prompt:
        kind == GameQuestionKind.grammar &&
            (questionText.trim().isEmpty ||
                (!isPlural && (answerText.trim().isEmpty || !hasGrammarAnswer)))
        ? questionText
        : savedPrompt,
    answer: kind == GameQuestionKind.speaking ? '' : answerText,
    choices: kind == GameQuestionKind.grammar ? grammarOptions : const [],
  );
}

typedef SocialQuestionDraft = ({
  String title,
  String scene,
  String category,
  int entryLevel,
  List<MySocialChoice> choices,
});

GameQuestionPreview socialQuestionPreview(SocialQuestionDraft draft) => (
  prompt: [
    draft.title,
    draft.scene,
  ].where((text) => text.trim().isNotEmpty).join('\n\n'),
  answer:
      draft.choices.where((choice) => choice.isBest).firstOrNull?.text ?? '',
  choices: [
    if (draft.choices.any((choice) => choice.text.trim().isNotEmpty))
      for (final option in draft.choices) option.text,
  ],
);
