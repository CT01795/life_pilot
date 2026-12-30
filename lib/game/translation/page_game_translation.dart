import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/translation/controller_game_translation.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/game/translation/model_game_translation.dart';
import 'package:life_pilot/game/translation/translation_game_source.dart';
import 'package:life_pilot/game/game_question_authoring_rules.dart';
import 'package:life_pilot/game/game_text_sizing.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/widgets_game_answer_feedback.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class PageGameTranslation extends StatefulWidget {
  final String gameId;
  final String gameName;
  int gameLevel;
  final String questionBank;
  final TranslationGameSource? service;
  final TranslationGameSource? offlineSource;
  final String? offlineOwner;
  PageGameTranslation({
    super.key,
    required this.gameId,
    required this.gameLevel,
    required this.gameName,
    this.questionBank = 'admin',
    this.service,
  }) : offlineSource = null,
       offlineOwner = null;

  PageGameTranslation.offline({
    super.key,
    required TranslationGameSource this.offlineSource,
    required String this.offlineOwner,
    required this.gameName,
    required this.gameId,
    required this.gameLevel,
  }) : questionBank = 'my',
       service = null;

  @override
  State<PageGameTranslation> createState() => _PageGameTranslationState();
}

class _PageGameTranslationState extends State<PageGameTranslation> {
  late final ControllerGameTranslation controller;

  @override
  void initState() {
    super.initState();
    final auth = widget.offlineOwner == null
        ? context.read<ControllerAuth>()
        : null;
    final owner = widget.offlineOwner ?? auth?.currentAccount;
    controller = ControllerGameTranslation(
      gameId: widget.gameId,
      gameLevel: widget.gameLevel == -1 ? 1 : widget.gameLevel,
      gameName: widget.gameName,
      questionBank: widget.questionBank,
      userName: owner ?? AuthConstants.guest,
      service: widget.offlineSource ?? widget.service ?? ServiceGame(),
      deviceSpeechOnly:
          widget.offlineSource != null ||
          auth?.preferredStorage == DataStorageLocation.local,
      maxQuestions: widget.gameLevel == -1 ? 10 : 999,
    );
    controller.loadNextQuestion();
  }

  // 呼叫這個方法答題並判斷是否完成題數
  Future<void> onAnswer(String option) async {
    await controller.answer(option);
  }

  Widget _speechHint({required bool available, required Widget child}) =>
      available ? GameSpeechTooltip(child: child) : child;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameExitDetails(
    readScore: () => controller.score,
    child: _buildGame(context),
  );

  Widget _buildGame(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        final colors = Theme.of(context).colorScheme;
        final isCompact = MediaQuery.sizeOf(context).width < 600;
        // ✅ 判斷遊戲是否完成
        if (controller.isFinished) {
          return GameRoundSettlement(
            result: controller.roundResult,
            fallback: (
              gameName: widget.gameName,
              gameId: widget.gameId,
              level: widget.gameLevel,
              bank: widget.questionBank,
            ),
          );
        }

        if (controller.loadError != null) {
          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                tooltip: loc.back,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.loadError
                            is OfflineTranslationQuestionUnavailable
                        ? loc.noMyQuestions
                        : loc.unknownError,
                  ),
                  Gaps.h8,
                  ElevatedButton(
                    onPressed: controller.retry,
                    child: Text(loc.retry),
                  ),
                ],
              ),
            ),
          );
        }

        if (controller.isLoading || controller.currentQuestion == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final q = controller.currentQuestion!;
        final canReadQuestion = controller.canSpeak(q.group, true);
        final canReadOptions = controller.canSpeak(q.group, false);
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: loc.back,
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.maybePop(context);
              },
            ),
            title: Text(
              loc.gameTitleScore(loc.translationTitle, controller.score),
            ),
            actions: [
              GameHelpButton(
                kind: GameHelpKind.translation,
                speech: GameHelpSpeech.fromAvailability(
                  available: canReadQuestion || canReadOptions,
                  deviceOnly: controller.offlineSpeech != null,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: Insets.all8,
                    child: SizedBox(
                      width: double.infinity, // 寬度等於螢幕寬度
                      child: _speechHint(
                        available: canReadQuestion,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.surfaceContainerHigh,
                            disabledBackgroundColor:
                                colors.surfaceContainerHigh,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: canReadQuestion
                              ? () =>
                                    controller.speak(q.question, q.group, true)
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.max, // 🔹 改成 max，佔滿整個按鈕
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              if (canReadQuestion)
                                IconButton(
                                  tooltip: loc.pressToPlayAudio,
                                  onPressed: () => controller.speak(
                                    q.question,
                                    q.group,
                                    true,
                                  ),
                                  style: IconButton.styleFrom(
                                    minimumSize: const Size(56, 56),
                                  ),
                                  icon: Icon(
                                    Icons.volume_up,
                                    color: colors.onSurface,
                                  ),
                                  iconSize: isCompact ? 40 : 48,
                                ),
                              Gaps.w8,
                              Expanded(
                                child: Text(
                                  q.question,
                                  style: TextStyle(
                                    fontSize: GameTextSizing.question(
                                      context,
                                      q.question,
                                      dense:
                                          GameQuestionAuthoringRules.isNumberedLanguageGame(
                                            widget.gameName,
                                          ),
                                    ),
                                    color: colors.onSurface,
                                  ),
                                  textAlign: TextAlign.start,
                                  softWrap: true, // 允許換行
                                  overflow: TextOverflow.visible,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Gaps.h8,
                  if (controller.answerFeedback case final feedback?)
                    GameAnswerFeedbackCard(feedback: feedback),
                  // 三個答案按鈕
                  ...q.options.map((opt) {
                    final feedback = controller.feedbackFor(opt);
                    final (
                      buttonColor,
                      borderColor,
                      statusIcon,
                    ) = switch (feedback) {
                      TranslationOptionFeedback.neutral => (
                        colors.secondaryContainer,
                        colors.onSecondaryContainer,
                        null,
                      ),
                      TranslationOptionFeedback.correct => (
                        colors.primaryContainer,
                        colors.onPrimaryContainer,
                        Icon(
                          Icons.check_rounded,
                          color: colors.onPrimaryContainer,
                          size: 32,
                        ),
                      ),
                      TranslationOptionFeedback.incorrect => (
                        colors.errorContainer,
                        colors.onErrorContainer,
                        Icon(
                          Icons.clear_rounded,
                          color: colors.onErrorContainer,
                          size: 32,
                        ),
                      ),
                    };
                    return Padding(
                      padding: Insets.all8,
                      child: SizedBox(
                        width: double.infinity, // 寬度等於螢幕寬度
                        child: _speechHint(
                          available: canReadOptions,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: buttonColor,
                              disabledBackgroundColor: buttonColor,
                            ),
                            onPressed: canReadOptions
                                ? () => controller.speak(opt, q.group, false)
                                : controller.canAnswer
                                ? () => onAnswer(opt)
                                : null,
                            child: Row(
                              mainAxisSize:
                                  MainAxisSize.max, // 🔹 改成 max，佔滿整個按鈕
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                // ⭐ 改成自訂 CheckBox 風格的 Radio
                                Tooltip(
                                  message: loc.checkOption,
                                  child: GestureDetector(
                                    onTap: controller.canAnswer
                                        ? () => onAnswer(opt)
                                        : null,
                                    child: Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: buttonColor,
                                        shape: BoxShape.rectangle,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: borderColor),
                                      ),
                                      child: Center(
                                        child: opt == controller.lastAnswer
                                            ? Icon(
                                                Icons.check,
                                                color: borderColor,
                                                size: 48,
                                              )
                                            : SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ),
                                Gaps.w24,
                                Expanded(
                                  child: Text(
                                    opt,
                                    style: TextStyle(
                                      fontSize: GameTextSizing.answer(
                                        context,
                                        opt,
                                      ),
                                      color: borderColor,
                                    ),
                                    softWrap: true, // 允許自動換行
                                    textAlign: TextAlign.start,
                                  ),
                                ),
                                Gaps.w8,
                                // ⭐ 這裡必須安全顯示
                                statusIcon ?? SizedBox.shrink(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
