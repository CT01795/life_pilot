import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/game/model_game_question_draft.dart';
import 'package:life_pilot/game/service_game.dart';

/// Only the existing write methods are used; preview has no service dependency.
class ControllerGameQuestionEditor {
  const ControllerGameQuestionEditor(this._service);
  final ServiceGame _service;

  Future<void> saveQuestion(GameQuestionDraft draft, {String? id}) {
    final question = draft.savedPrompt;
    final answer = draft.savedAnswer;
    final group = draft.group;
    final level = draft.level;
    return switch ((draft.kind, id)) {
      (GameQuestionKind.grammar, null) => _service.addGrammarQuestion(
        question: question,
        answer: answer,
        group: group,
        level: level,
        options: draft.grammarOptions,
      ),
      (GameQuestionKind.grammar, final id?) => _service.updateGrammarQuestion(
        id: id,
        question: question,
        answer: answer,
        group: group,
        level: level,
        options: draft.grammarOptions,
      ),
      (GameQuestionKind.sentence || GameQuestionKind.speaking, null) =>
        _service.addSentenceQuestion(
          question: question,
          answer: answer,
          group: group,
          level: level,
        ),
      (GameQuestionKind.sentence || GameQuestionKind.speaking, final id?) =>
        _service.updateSentenceQuestion(
          id: id,
          question: question,
          answer: answer,
          group: group,
          level: level,
        ),
      (GameQuestionKind.translation, null) => _service.addTranslationQuestion(
        question: question,
        answer: answer,
        group: group,
        level: level,
      ),
      (GameQuestionKind.translation, final id?) =>
        _service.updateTranslationQuestion(
          id: id,
          question: question,
          answer: answer,
          group: group,
          level: level,
        ),
    };
  }

  Future<void> saveSocial(SocialQuestionDraft draft, {String? id}) {
    final choices = [
      for (final choice in draft.choices)
        {
          'option_text': choice.text.trim(),
          'score': choice.isBest ? 10 : choice.score,
          'feedback': choice.feedback.trim(),
          'is_best': choice.isBest,
        },
    ];
    return id == null
        ? _service.addSocialQuestion(
            title: draft.title,
            scene: draft.scene,
            category: draft.category,
            level: draft.entryLevel,
            choices: choices,
          )
        : _service.updateSocialQuestion(
            id: id,
            title: draft.title,
            scene: draft.scene,
            category: draft.category,
            choices: choices,
          );
  }

  Future<void> refreshUsageAfterCreate(ControllerAuth? auth) async {
    try {
      await ControllerGameQuestionUsage.refresh(auth, _service);
    } catch (_) {
      // An unavailable usage summary does not undo a committed save.
    }
  }
}
