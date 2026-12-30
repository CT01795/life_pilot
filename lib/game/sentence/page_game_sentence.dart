// ignore_for_file: deprecated_member_use

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/game/game_text_sizing.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/sentence/controller_game_sentence.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/sentence/model_game_sentence.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game_speech.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class PageGameSentence extends StatefulWidget {
  final String gameId;
  int gameLevel;
  final String questionBank;
  final ServiceGame? service;
  final ServiceGameSpeech? speech;
  final ServiceOfflineGame? offline;
  PageGameSentence({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.questionBank = 'admin',
    this.service,
    this.speech,
    this.offline,
  });

  @override
  State<PageGameSentence> createState() => _PageGameSentenceState();
}

class _PageGameSentenceState extends State<PageGameSentence> {
  late final ControllerGameSentence controller;

  @override
  void initState() {
    super.initState();

    final offline = widget.offline;
    final auth = offline == null ? context.read<ControllerAuth>() : null;
    final owner = offline?.profile.account ?? auth?.currentAccount;
    controller = ControllerGameSentence(
      gameId: widget.gameId,
      gameLevel: widget.gameLevel == -1 ? 1 : widget.gameLevel,
      questionBank: widget.questionBank,
      userName: owner ?? AuthConstants.guest,
      service: offline ?? widget.service ?? ServiceGame(),
      deviceSpeechOnly:
          offline != null ||
          auth?.preferredStorage == DataStorageLocation.local,
      speech: widget.speech,
      maxQuestions: widget.gameLevel == -1 ? 10 : 999,
    );
    controller.loadNextQuestion();
  }

  // 呼叫這個方法答題並判斷是否完成題數
  void onAnswer() {
    controller.checkAnswer();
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

  Widget _buildGame(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (!controller.isFinished) return _buildRound(context);
      return GameRoundSettlement(
        result: controller.roundResult,
        fallback: (
          gameName: AppLocalizations.of(context)!.wordSentenceBuilderTitle,
          gameId: widget.gameId,
          level: widget.gameLevel,
          bank: widget.questionBank,
        ),
      );
    },
  );

  Widget _buildRound(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        actions: [
          GameHelpButton(
            kind: GameHelpKind.sentence,
            speech: GameHelpSpeech.fromAvailability(
              available: controller.audioEnabled,
              deviceOnly: controller.offlineSpeech != null,
            ),
          ),
        ],
        leading: IconButton(
          tooltip: loc.back,
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        title: AnimatedBuilder(
          animation: controller,
          builder: (_, _) {
            return Text(
              loc.gameTitleScore(
                loc.wordSentenceBuilderTitle,
                controller.score,
              ),
            );
          },
        ),
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          if (controller.loadError != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(loc.unknownError),
                  Gaps.h8,
                  ElevatedButton(
                    onPressed: controller.loadNextQuestion,
                    child: Text(loc.retry),
                  ),
                ],
              ),
            );
          }

          if (controller.isLoading || controller.currentQuestion == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Column(
            children: [
              // 第一列：喇叭按鈕
              Padding(
                padding: const EdgeInsets.all(6.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (controller.audioEnabled) ...[
                      IconButton(
                        tooltip: loc.pressToPlayAudio,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(68, 68),
                        ),
                        icon: Icon(
                          Icons.volume_up,
                          size: 60,
                          color: colors.primary,
                        ),
                        onPressed: () async => await controller.speak(
                          controller.currentQuestion!.correctAnswer,
                        ),
                      ),
                      Gaps.w36,
                    ],
                    Tooltip(
                      message: controller.canCheckAnswer
                          ? loc.check
                          : loc.answerBeforeCheck,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: controller.canCheckAnswer ? onAnswer : null,
                        child: Text(
                          loc.check,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (controller.isRightAnswer != null)
                Container(
                  padding: EdgeInsets.all(8),
                  width: double.infinity, // 允許換行最重要
                  decoration: BoxDecoration(
                    color: controller.isRightAnswer == true
                        ? colors.primaryContainer
                        : colors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center, // ⬅ 水平置中
                    crossAxisAlignment: CrossAxisAlignment.center, // ⬅ 垂直置中
                    children: [
                      Icon(
                        controller.isRightAnswer == true
                            ? Icons.check_circle
                            : Icons.close,
                        color: controller.isRightAnswer == true
                            ? colors.onPrimaryContainer
                            : colors.onErrorContainer,
                        size: 36,
                      ),
                      Gaps.w8,

                      /// 不用 Expanded → 用 Flexible 才不會把 icon 推開
                      Flexible(
                        child: Text(
                          controller.currentQuestion!.correctAnswer,
                          style: TextStyle(
                            fontSize: GameTextSizing.answer(
                              context,
                              controller.currentQuestion!.correctAnswer,
                            ),
                            color: controller.isRightAnswer == true
                                ? colors.onPrimaryContainer
                                : colors.onErrorContainer,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center, // 文字置中
                          softWrap: true,
                        ),
                      ),
                    ],
                  ),
                ),
              Gaps.h16,
              // 第二列：答案填答區
              LayoutBuilder(
                builder: (context, constraints) {
                  // 計算每個字塊寬度，最大不超過父容器寬度
                  final minHeight = 80.0;
                  return Container(
                    padding: EdgeInsets.symmetric(vertical: 3, horizontal: 6),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Wrap(
                      spacing: 4, // 水平間距
                      runSpacing: 4, // 垂直間距
                      alignment: WrapAlignment.center,
                      children: List.generate(controller.answerSlots.length, (
                        index,
                      ) {
                        final word = controller.answerSlots[index];
                        final fontSize = GameTextSizing.answer(
                          context,
                          word?.text ?? '',
                        );
                        final width = word == null
                            ? 80.0
                            : max(80.0, word.text.length * 40.0);

                        return DragTarget<WordItem>(
                          onWillAcceptWithDetails: (detail) =>
                              controller.canMoveWordToSlot(index, detail.data),
                          onAcceptWithDetails: (detail) {
                            controller.moveWordToSlot(index, detail.data);
                          },
                          builder: (context, candidateData, rejectedData) {
                            return AnimatedContainer(
                              duration: Duration(milliseconds: 200),
                              width: width,
                              padding: EdgeInsets.symmetric(
                                vertical: 3,
                                horizontal: 6,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: word == null
                                    ? colors.surfaceContainerHighest
                                    : colors.primaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: word == null
                                  ? SizedBox(height: minHeight)
                                  : Draggable<WordItem>(
                                      maxSimultaneousDrags:
                                          controller.canArrange ? 1 : 0,
                                      data: word,
                                      feedback: Material(
                                        child: Container(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 3,
                                            horizontal: 6,
                                          ),
                                          color: colors.primaryContainer,
                                          child: Text(
                                            word.text,
                                            style: TextStyle(
                                              fontSize: fontSize,
                                              color: colors.onPrimaryContainer,
                                            ),
                                          ),
                                        ),
                                      ),
                                      childWhenDragging: Container(
                                        width: width,
                                        height: minHeight,
                                        color: colors.secondaryContainer,
                                      ),
                                      child: Tooltip(
                                        message: loc.dragItem,
                                        child: Text(
                                          word.text,
                                          style: TextStyle(
                                            fontSize: fontSize,
                                            color: colors.onPrimaryContainer,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                            );
                          },
                        );
                      }),
                    ),
                  );
                },
              ),
              Gaps.h16,
              // 第三列：待用區（整個區域作 DragTarget）
              Expanded(
                child: DragTarget<WordItem>(
                  onWillAcceptWithDetails: (detail) =>
                      controller.canReturnWord(detail.data),
                  onAcceptWithDetails: (detail) {
                    controller.returnWordToBank(detail.data);
                  },
                  builder: (context, candidateData, rejectedData) {
                    return Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(vertical: 3, horizontal: 6),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainer,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.center, // Row 水平置中
                        mainAxisAlignment: MainAxisAlignment.start, // 垂直靠上
                        children: [
                          Wrap(
                            spacing: 8, // 水平間距
                            runSpacing: 8, // 垂直間距
                            alignment: WrapAlignment.center,
                            children: controller.options.map((word) {
                              return Draggable<WordItem>(
                                maxSimultaneousDrags: controller.canArrange
                                    ? 1
                                    : 0,
                                data: word,
                                feedback: Material(
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 3,
                                      horizontal: 6,
                                    ),
                                    color: colors.primaryContainer,
                                    child: Text(
                                      word.text,
                                      style: TextStyle(
                                        fontSize: GameTextSizing.answer(
                                          context,
                                          word.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                childWhenDragging: Container(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 3,
                                    horizontal: 6,
                                  ),
                                  margin: EdgeInsets.symmetric(horizontal: 4),
                                  color: colors.secondaryContainer,
                                  child: Text(
                                    word.text,
                                    style: TextStyle(
                                      fontSize: GameTextSizing.answer(
                                        context,
                                        word.text,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Tooltip(
                                  message: loc.dragItem,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 3,
                                      horizontal: 6,
                                    ),
                                    margin: EdgeInsets.symmetric(horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: colors.primaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      word.text,
                                      style: TextStyle(
                                        fontSize: GameTextSizing.answer(
                                          context,
                                          word.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
