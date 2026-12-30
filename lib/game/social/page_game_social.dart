import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/game/game_text_sizing.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/social/controller_game_social.dart';
import 'package:life_pilot/game/social/widgets_social_option.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/widgets_game_answer_feedback.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class PageGameSocial extends StatefulWidget {
  final String gameId;
  int gameLevel;
  final String questionBank;
  final ServiceOfflineGame? offline;
  PageGameSocial({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.questionBank = 'admin',
    this.offline,
  });

  @override
  State<PageGameSocial> createState() => _PageGameSocialState();
}

class _PageGameSocialState extends State<PageGameSocial> {
  late final ControllerGameSocial controller;

  @override
  void initState() {
    super.initState();

    final offline = widget.offline;
    final auth = offline == null ? context.read<ControllerAuth>() : null;
    controller = ControllerGameSocial(
      gameId: widget.gameId,
      gameLevel: widget.gameLevel == -1 ? 1 : widget.gameLevel,
      userName:
          offline?.profile.account ??
          auth?.currentAccount ??
          AuthConstants.guest,
      service: offline ?? ServiceGame(),
      deviceSpeechOnly:
          offline != null ||
          auth?.preferredStorage == DataStorageLocation.local,
      questionBank: widget.questionBank,
      maxQuestions: widget.gameLevel == -1 ? 10 : 999,
    );
    controller.loadNextQuestion();
  }

  // 呼叫這個方法答題並判斷是否完成題數
  Future<void> onAnswer(String option) async {
    await controller.answer(option);
  }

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
              gameName: loc.socialTitle,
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
                  Text(loc.unknownError),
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
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: loc.back,
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.maybePop(context);
              },
            ),
            title: Text(loc.gameTitleScore(loc.socialTitle, controller.score)),
            actions: [
              GameHelpButton(
                kind: GameHelpKind.social,
                speech: GameHelpSpeech.fromAvailability(
                  available:
                      controller.canSpeak(q.scene) ||
                      q.options.any(controller.canSpeak),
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
                      child: GameSpeechTooltip(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.surfaceContainerHigh,
                            disabledBackgroundColor:
                                colors.surfaceContainerHigh,
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: controller.canSpeak(q.scene)
                              ? () => controller.speak(q.scene)
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.max, // 🔹 改成 max，佔滿整個按鈕
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              if (controller.canSpeak(q.scene))
                                IconButton(
                                  tooltip: loc.pressToPlayAudio,
                                  onPressed: () => controller.speak(q.scene),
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
                                  q.scene,
                                  style: TextStyle(
                                    fontSize: GameTextSizing.question(
                                      context,
                                      q.scene,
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
                  for (final option in q.options)
                    WidgetsSocialOption(
                      option: option,
                      feedback: controller.feedbackFor(option),
                      selected: option == controller.lastAnswer,
                      canAnswer: controller.canAnswer,
                      onAnswer: () => onAnswer(option),
                      onSpeak: controller.canSpeak(option)
                          ? () => controller.speak(option)
                          : null,
                      fontSize: GameTextSizing.answer(context, option),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
