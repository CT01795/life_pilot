// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/game/game_text_sizing.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/grammar/controller_game_grammar.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/grammar/model_game_grammar.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game_speech.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/widgets_game_answer_feedback.dart';
import 'package:provider/provider.dart';

// ignore: must_be_immutable
class PageGameGrammar extends StatefulWidget {
  final String gameId;
  int gameLevel;
  final String questionBank;
  final ServiceGame? service;
  final ServiceGameSpeech? speech;
  final ServiceOfflineGame? offline;
  PageGameGrammar({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.questionBank = 'admin',
    this.service,
    this.speech,
    this.offline,
  });

  @override
  State<PageGameGrammar> createState() => _PageGameGrammarState();
}

class _PageGameGrammarState extends State<PageGameGrammar> {
  late final ControllerGameGrammar controller;
  late int playerMaxHp;
  late int monsterMaxHp;

  @override
  void initState() {
    super.initState();

    final offline = widget.offline;
    final auth = offline == null ? context.read<ControllerAuth>() : null;
    final owner = offline?.profile.account ?? auth?.currentAccount;
    controller = ControllerGameGrammar(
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
      model: ModelGameGrammar(),
    );

    controller.startBattle(widget.gameLevel);
    playerMaxHp = controller.model.player.hp;
    monsterMaxHp = controller.model.monster!.hp;
  }

  // 題數限制與結束判斷由 Controller 統一管理。
  Future<void> onAnswer(String userAnswer) async {
    await controller.answer(userAnswer);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameExitDetails(
    readScore: () => controller.model.player.hp,
    child: _buildGame(context),
  );

  Widget _buildGame(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final loc = AppLocalizations.of(context)!;
        if (controller.isFinished) {
          return GameRoundSettlement(
            result: controller.roundResult,
            fallback: (
              gameName: loc.englishRpgAdventureTitle,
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
                    onPressed: controller.loadNextQuestion,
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

        return Scaffold(
          backgroundColor: Color(0xFFF5F7FA),
          appBar: AppBar(
            backgroundColor: Color(0xFF4DB6AC),
            leading: IconButton(
              tooltip: loc.back,
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.maybePop(context);
              },
            ),
            title: Text(
              loc.gameTitleScore(
                loc.englishRpgAdventureTitle,
                controller.model.player.hp,
              ),
            ),
            actions: [
              GameHelpButton(
                kind: GameHelpKind.grammar,
                speech: GameHelpSpeech.fromAvailability(
                  available: controller.audioEnabled,
                  deviceOnly: controller.offlineSpeech != null,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    // 🧑 玩家血條（左側）
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.favorite, color: Colors.red),
                              Gaps.w8,
                              Text(
                                '${controller.model.player.hp}',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          Gaps.h4,
                          hpBar(
                            current: controller.model.player.hp,
                            max: playerMaxHp,
                            color: Colors.red,
                          ),
                        ],
                      ),
                    ),
                    Gaps.w24, // 左右間距
                    // 👾 怪物血條（右側）
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Text(
                                '${controller.model.monster!.hp}',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Gaps.w8,
                              Icon(Icons.android, color: Color(0xFF7E57C2)),
                            ],
                          ),
                          Gaps.h4,
                          hpBar(
                            current: controller.model.monster!.hp,
                            max: monsterMaxHp,
                            color: Color(0xFF7E57C2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Gaps.h8,
              // 第一列：喇叭按鈕
              Padding(
                padding: const EdgeInsets.all(4.0),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center, // 🔥 整組置中
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (controller.audioEnabled) ...[
                          IconButton(
                            tooltip: loc.pressToPlayAudio,
                            style: IconButton.styleFrom(
                              minimumSize: const Size(56, 56),
                            ),
                            icon: Icon(
                              Icons.volume_up,
                              size: 48,
                              color: Color(0xFF26A69A),
                            ),
                            onPressed: () => controller.speak(
                              controller.currentQuestion!.spokenQuestion,
                            ),
                          ),
                          Gaps.w8, // 🔥 小間距就好
                        ],
                        Flexible(
                          child: Text(
                            controller.currentQuestion!.question,
                            style: TextStyle(
                              fontSize: GameTextSizing.question(
                                context,
                                controller.currentQuestion!.question,
                              ),
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF263238),
                            ),
                            textAlign: TextAlign.center,
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (controller.answerFeedback case final feedback?)
                GameAnswerFeedbackCard(feedback: feedback),
              Gaps.h8,
              // 第二列：答案填答區
              ...controller.model.currentQuestion!.options.map(
                (opt) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 6,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF64B5F6),
                        padding: EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: controller.canAnswer
                          ? () => onAnswer(opt)
                          : null,
                      child: Text(
                        opt,
                        style: TextStyle(
                          fontSize: GameTextSizing.answer(context, opt),
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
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

Widget hpBar({required int current, required int max, required Color color}) {
  final percent = (current / max).clamp(0.0, 1.0);

  return ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LinearProgressIndicator(
      value: percent,
      minHeight: 10,
      backgroundColor: color.withValues(alpha: 0.2),
      valueColor: AlwaysStoppedAnimation(color),
    ),
  );
}
