// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:life_pilot/game/model_game_round_result.dart';

import 'package:flutter/foundation.dart';
import 'package:life_pilot/game/game_prompt_speech.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/utils/tts/native_speech.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/game/mario_translation/model_game_mario_translation.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/tts/tts_stub.dart'
    if (dart.library.html) 'package:life_pilot/utils/tts/tts_web.dart';

class ControllerGameMarioTranslation extends SafeChangeNotifier {
  final String userName;
  final ServiceGame service;
  final String gameId;
  final int gameLevel;
  final String questionBank;
  final bool audioEnabled;
  final ServiceOfflineTranslationSpeech? offlineSpeech;

  ModelGameMarioTranslation? currentQuestion;
  int score = 0; // +1 / -1
  int scoreMinus = 0; // +1 / -1
  bool isFinished = false;
  GameRoundResult get roundResult =>
      (score: score + scoreMinus, passed: score >= 100);
  bool isLoading = false;
  String? lastAnswer; // 使用者選的答案
  bool showCorrectAnswer = false; // 是否要顯示正確答案
  int answeredCount = 0;
  int maxQuestions = 10;

  ControllerGameMarioTranslation({
    required this.userName,
    required this.service,
    required this.gameId, // 初始化
    required this.gameLevel,
    this.questionBank = 'admin',
    bool audioEnabled = true,
    ServiceOfflineTranslationSpeech? offlineSpeech,
    bool deviceSpeechOnly = false,
    required this.maxQuestions,
  }) : audioEnabled = audioEnabled && !deviceSpeechOnly,
       offlineSpeech =
           offlineSpeech ??
           (deviceSpeechOnly ? ServiceOfflineTranslationSpeech() : null) {
    if (this.offlineSpeech case final local?) {
      unawaited(
        local.initialize().then((_) {
          if (!notifierDisposed) notifyListeners();
        }),
      );
    }
  }

  bool canSpeak(String text) =>
      offlineSpeech?.supports(speechLanguageForText(text)) ?? audioEnabled;

  late final GamePromptSpeech? _ttsAudio = audioEnabled
      ? GamePromptSpeech()
      : null;
  Future<void> speak(String text) async {
    if (notifierDisposed) return;
    if (offlineSpeech case final local?) {
      await local.speak(text, speechLanguageForText(text));
      return;
    }
    if (!audioEnabled) return;
    try {
      if (text.isEmpty) return;

      if (kIsWeb) {
        await speakWeb(text);
        return;
      }

      await _ttsAudio?.speak(
        text: text,
        languageCode: speechLanguageForText(text),
      );
    } catch (error, stackTrace) {
      logger.e(
        'Mario translation audio failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> loadNextQuestion() async {
    if (notifierDisposed || isFinished || isLoading) return;
    if (score >= 100 || score < -20) {
      await _finish(score >= 100);
      return;
    }

    isLoading = true;
    lastAnswer = null;
    showCorrectAnswer = false;
    notifyListeners();

    try {
      final question = await service.fetchMarioTranslationQuestion(
        userName,
        gameLevel,
        questionBank: questionBank,
      );
      if (notifierDisposed) return;
      currentQuestion = question;
      unawaited(speak(question.question));
    } finally {
      isLoading = false;
      if (!notifierDisposed) notifyListeners();
    }
  }

  Map<String, Set<String>> synonyms = {};
  bool isAnswering = false;
  Future<bool> answer(String answer) async {
    final question = currentQuestion;
    if (notifierDisposed || isFinished || question == null || isAnswering) {
      return false;
    }
    isAnswering = true;
    try {
      final normalized = answer.toLowerCase();
      var isRightAnswer = normalized == question.correctAnswer.toLowerCase();
      if (!isRightAnswer) {
        final key = question.question.toLowerCase();
        final alternatives = synonyms[key] ?? await _loadSynonymsSafely(key);
        if (notifierDisposed || !identical(currentQuestion, question)) {
          return false;
        }
        synonyms[key] = alternatives;
        isRightAnswer = alternatives.contains(normalized);
      }

      lastAnswer = answer;
      answeredCount++;
      if (isRightAnswer) {
        score += 4;
      } else {
        score -= 4;
        scoreMinus -= 4;
        showCorrectAnswer = true; // 顯示正確答案
      }
      notifyListeners();

      unawaited(
        _submitAnswerSafely(
          questionId: question.questionId,
          answer: answer,
          isRightAnswer: isRightAnswer,
        ),
      );
      if (answeredCount >= maxQuestions || score >= 100 || score < -20) {
        await _finish(score >= 100);
      }
      return isRightAnswer;
    } finally {
      isAnswering = false;
    }
  }

  Future<void> _saveScore(bool isPass) async {
    await service.saveUserGameScore(
      newUserName: userName,
      newScore: parseDoubleValue(score + scoreMinus),
      newGameId: gameId, // 使用傳入的 gameId
      newIsPass: isPass,
    );
  }

  Future<void> _finish(bool isPass) async {
    if (isFinished || notifierDisposed) return;
    isFinished = true;
    try {
      await _saveScore(isPass);
    } catch (error, stackTrace) {
      logger.e(
        'Save Mario translation progress failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (!notifierDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _ttsAudio?.dispose();
    if (offlineSpeech case final local?) unawaited(local.dispose());
    super.dispose();
  }

  Future<Set<String>> _loadSynonymsSafely(String question) async {
    try {
      return await service.getSynonyms(question);
    } catch (error, stackTrace) {
      logger.e(
        'Load Mario translation synonyms failed',
        error: error,
        stackTrace: stackTrace,
      );
      return <String>{};
    }
  }

  Future<void> _submitAnswerSafely({
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    try {
      await service.submitTranslationAnswer(
        userName: userName,
        questionId: questionId,
        answer: answer,
        isRightAnswer: isRightAnswer,
      );
    } catch (error, stackTrace) {
      logger.e(
        'Submit Mario translation answer failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
