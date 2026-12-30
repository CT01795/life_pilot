import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/word_search/controller_game_word_search.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/word_search/model_game_word_search.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/game_text_sizing.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class PageGameWordSearch extends StatefulWidget {
  final String gameId;
  int gameLevel;
  final String questionBank;
  final ServiceOfflineGame? offline;
  final ServiceGame? service;
  PageGameWordSearch({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.questionBank = 'admin',
    this.offline,
    this.service,
  });

  @override
  State<PageGameWordSearch> createState() => _PageGameWordSearchState();
}

class _PageGameWordSearchState extends State<PageGameWordSearch> {
  late final ControllerGameWordSearch controller;

  @override
  void initState() {
    super.initState();

    final offline = widget.offline;
    final auth = offline == null ? context.read<ControllerAuth>() : null;
    final owner = offline?.profile.account ?? auth?.currentAccount;
    controller = ControllerGameWordSearch(
      gameId: widget.gameId,
      gameLevel: widget.gameLevel == -1 ? 1 : widget.gameLevel,
      questionBank: widget.questionBank,
      userName: owner ?? AuthConstants.guest,
      service: offline ?? widget.service ?? ServiceGame(),
      deviceSpeechOnly:
          offline != null ||
          auth?.preferredStorage == DataStorageLocation.local,
      maxQuestions: widget.gameLevel == -1 ? 10 : 999,
      board: WordSearchBoard(12), // ⭐ 12x12 Grid
      currentQuestion: ModelGameWordSearch(questionId: '', question: ''),
    );
    controller.loadNextQuestion();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Widget _speechHint({required Widget child}) =>
      controller.audioEnabled ? GameSpeechTooltip(child: child) : child;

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
              gameName: loc.wordSearchTitle,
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

        if (controller.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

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
              loc.gameTitleScore(loc.wordSearchTitle, controller.score),
            ),
            actions: [
              GameHelpButton(
                kind: GameHelpKind.wordSearch,
                speech: GameHelpSpeech.fromAvailability(
                  available: controller.audioEnabled,
                  deviceOnly: controller.offlineSpeech != null,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // ⭐ 題目顯示
              Padding(
                padding: Insets.all8,
                child: SizedBox(
                  width: double.infinity, // 寬度等於螢幕寬度
                  child: _speechHint(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.surfaceContainerHigh,
                        disabledBackgroundColor: colors.surfaceContainerHigh,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: controller.audioEnabled
                          ? () => controller.speak(
                              controller.currentQuestion.question,
                            )
                          : null,
                      child: Row(
                        mainAxisSize: MainAxisSize.max, // 🔹 改成 max，佔滿整個按鈕
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          if (controller.audioEnabled)
                            IconButton(
                              tooltip: loc.pressToPlayAudio,
                              onPressed: () => controller.speak(
                                controller.currentQuestion.question,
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
                              controller.currentQuestion.question,
                              style: TextStyle(
                                fontSize: GameTextSizing.question(
                                  context,
                                  controller.currentQuestion.question,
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
              // ⭐ 提交按鈕（保險）
              Padding(
                padding: Insets.all8,
                child: Tooltip(
                  message: controller.board.currentSelection.isEmpty
                      ? loc.answerBeforeCheck
                      : loc.submitAnswer,
                  child: ElevatedButton(
                    onPressed: controller.canSubmit
                        ? controller.submitSelection
                        : null,
                    child: Text(
                      loc.recordSubmit,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
              ),
              // ⭐ Word Search Grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: AspectRatio(
                    aspectRatio: 1, // 正方形
                    child: _WordSearchGrid(controller),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _WordSearchGrid extends StatelessWidget {
  final ControllerGameWordSearch controller;

  const _WordSearchGrid(this.controller);

  @override
  Widget build(BuildContext context) {
    final board = controller.board;
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        // 取可用寬高，選最小值作為正方形邊長
        final gridSize = board.size;
        final cellSize = constraints.maxWidth / gridSize; // 只用寬度
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: gridSize,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: 1, // 保持正方形
          ),
          itemCount: gridSize * gridSize,
          itemBuilder: (context, index) {
            final row = index ~/ gridSize;
            final col = index % gridSize;
            final cell = board.grid[row][col];

            return GestureDetector(
              onTapDown: (_) => controller.onSelectCell(cell),
              child: Container(
                width: cellSize,
                height: cellSize,
                decoration: BoxDecoration(
                  color: cell.correct
                      ? colors.primaryContainer
                      : cell.selected
                      ? colors.tertiaryContainer
                      : colors.surfaceContainerHighest,
                  border: cell.correct || cell.selected
                      ? Border.all(
                          color: cell.correct
                              ? colors.primary
                              : colors.tertiary,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      cell.letter.toLowerCase(),
                      style: TextStyle(
                        color: cell.correct
                            ? colors.onPrimaryContainer
                            : cell.selected
                            ? colors.onTertiaryContainer
                            : colors.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: cellSize * 0.6, // 字體大小約為格子大小 60%
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
