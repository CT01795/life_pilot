import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/steam_scratch_maze/controller_game_steam_scratch_maze.dart';
import 'package:life_pilot/game/steam_scratch_maze/model_scratch_maze_session.dart'
    show GameState;
import 'package:life_pilot/game/steam_scratch_maze/model_scratch_maze_generator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/controller_scratch_workbench.dart';
import 'package:life_pilot/game/steam_scratch_maze/model_game_steam_scratch_maze_level.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/game/steam_scratch_maze/page_game_steam_scratch_maze_blockly_editor.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/widgets_scratch_workbench.dart';
import 'package:life_pilot/game/steam_scratch_maze/widgets_game_steam_scratch_maze_game_board.dart';
import 'package:provider/provider.dart';

class PageGameSteamScratchMaze extends StatefulWidget {
  final String gameId;
  final int gameLevel;
  final ServiceOfflineGame? offline;
  const PageGameSteamScratchMaze({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.offline,
  });

  @override
  State<PageGameSteamScratchMaze> createState() =>
      _PageGameSteamScratchMazeState();
}

class _PageGameSteamScratchMazeState extends State<PageGameSteamScratchMaze> {
  late final ControllerGameSteamScratchMaze game;
  late final ControllerScratchWorkbench<Command> _workbench;

  @override
  void initState() {
    super.initState();

    final level = ModelScratchMazeGenerator().generateLevel(widget.gameLevel);

    game = ControllerGameSteamScratchMaze(
      gameId: widget.gameId,
      userName:
          widget.offline?.profile.account ??
          context.read<ControllerAuth>().currentAccount ??
          AuthConstants.guest,
      service: widget.offline ?? ServiceGame(),
      level: level,
    );

    // 監聽 game state 更新
    game.stateNotifier.addListener(() {
      if (mounted) setState(() {});
    });

    // 監聽遊戲事件
    game.eventStream.listen((event) async {
      if (mounted) showGameDialog(event);
    });

    _workbench = ControllerScratchWorkbench(execute: game.restartAndExecute);
    _workbench.messages.setMaxBlocks(
      game.level.treasure.y +
          game.level.treasure.x +
          game.level.obstacles.length,
    );
  }

  @override
  void dispose() {
    _workbench.dispose();
    game.dispose();
    super.dispose();
  }

  void showGameDialog(ModelGameEvent event) {
    if (!mounted) return;
    if (event.type == EnumGameEventType.none ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    if (event.type == EnumGameEventType.fruit ||
        event.type == EnumGameEventType.warning) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(event.message),
            duration: Duration(
              milliseconds: event.type == EnumGameEventType.fruit ? 300 : 1500,
            ),
          ),
        );
      return;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    final loc = AppLocalizations.of(context)!;
    unawaited(
      finishPuzzleRound(
        context,
        gameId: widget.gameId,
        level: widget.gameLevel,
        offline: widget.offline,
        gameName: loc.scratchMazeTitle,
        result: game.roundResult,
        tryAgain: game.resetGame,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => GameExitDetails(
    readScore: () => game.roundResult.score,
    child: _buildGame(context),
  );

  Widget _buildGame(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    // ---- 1. 計算 maxBlocks ----
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: loc.back,
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        title: Text(loc.scratchMazeTitle),
        actions: [GameHelpButton(kind: GameHelpKind.scratchMaze)],
      ),
      body: ScratchWorkbench<Command>(
        controller: _workbench,
        editor: PageGameSteamScratchMazeBlocklyEditor(
          messages: _workbench.messages,
          onCommandsReady: _workbench.acceptCommands,
        ),
        board: Container(
          color: Colors.black,
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 3.0,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final topOffset = 60.0; // 分數區高度
                final availableWidth = constraints.maxWidth;
                final availableHeight = max(
                  0.0,
                  constraints.maxHeight - topOffset - 10,
                );

                // 計算整個地圖最大 x/y
                final maxX = game.level.treasure.x.toInt();
                final maxY = game.level.treasure.y.toInt();

                // 每格大小自動計算
                final tileSize = min(
                  availableWidth / (maxX + 1),
                  availableHeight / (maxY + 1),
                );

                return Stack(
                  children: [
                    // 分數區
                    Positioned(
                      top: 0,
                      left: 16,
                      height: topOffset,
                      child: ValueListenableBuilder<GameState>(
                        valueListenable: game.stateNotifier,
                        builder: (context, state, _) {
                          return Text(
                            loc.gameScoreValue(state.score),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        },
                      ),
                    ),

                    // 地圖區
                    Positioned(
                      top: topOffset,
                      left: 0,
                      width: (maxX + 1) * tileSize,
                      height: (maxY + 1) * tileSize,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SizedBox(
                            width: (maxX + 1) * tileSize,
                            height: (maxY + 1) * tileSize,
                            child: WidgetsGameSteamScratchMazeGameBoard(
                              game: game,
                              tileSize: tileSize, // 傳入自動計算格子大小
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
