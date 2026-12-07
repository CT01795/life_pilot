import 'dart:math';

import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/steam_monomino/controller_game_steam_monomino.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/game/steam_monomino/model_game_steam_monomino.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/steam_monomino/widgets_game_steam_monomino.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class PageGameSteamMonomino extends StatefulWidget {
  final String gameId;
  final int gameLevel;
  final ServiceOfflineGame? offline;
  const PageGameSteamMonomino({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.offline,
  });

  @override
  State<PageGameSteamMonomino> createState() => _PageGameSteamMonominoState();
}

class _PageGameSteamMonominoState extends State<PageGameSteamMonomino> {
  late ControllerGameSteamMonomino controller;
  bool _checking = false;
  int _checkTicket = 0;
  int _hintTicket = 0;

  @override
  void initState() {
    super.initState();
    controller = ControllerGameSteamMonomino(
      userName:
          widget.offline?.profile.account ??
          context.read<ControllerAuth>().currentAccount ??
          AuthConstants.guest,
      service: widget.offline ?? ServiceGame(),
      gameId: widget.gameId,
      gameLevel: widget.gameLevel,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _checkPath() async {
    if (_checking) return;
    final ticket = ++_checkTicket;
    setState(() => _checking = true);
    try {
      await _showCheckResult();
    } catch (_) {
      if (!mounted || ticket != _checkTicket) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
      );
    } finally {
      if (mounted && ticket == _checkTicket) {
        setState(() => _checking = false);
      }
    }
  }

  void _restartLevel() {
    _checkTicket++;
    _hintTicket++;
    controller.resetLevel();
    setState(() => _checking = false);
  }

  Future<void> _showCheckResult() async {
    final revision = controller.boardRevision;
    final ok = await controller.checkPath();
    if (!mounted || revision != controller.boardRevision) return;
    setState(() {}); // 更新分數

    // 顯示結果
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
          ok
              ? '${AppLocalizations.of(context)!.gamePassed} 🎉'
              : '${AppLocalizations.of(context)!.gameFailed} 😢',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              if (ok) {
                await finishPuzzleRound(
                  context,
                  gameId: widget.gameId,
                  level: widget.gameLevel,
                  offline: widget.offline,
                );
              }
            },
            child: Text(AppLocalizations.of(context)!.confirm),
          ),
        ],
      ),
    );
  }

  final Map<EnumMonominoTileDirection, IconData> arrowIcons = {
    EnumMonominoTileDirection.up: Icons.arrow_upward,
    EnumMonominoTileDirection.down: Icons.arrow_downward,
    EnumMonominoTileDirection.left: Icons.arrow_back,
    EnumMonominoTileDirection.right: Icons.arrow_forward,
    EnumMonominoTileDirection.empty: Icons.circle_outlined,
  };

  Offset centerDragAnchorStrategy(
    Draggable<Object> draggable,
    BuildContext context,
    Offset position,
  ) {
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    // Offset 從 pointer 轉為 feedback 中心
    return size.center(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: loc.back,
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        title: Text(loc.monominoGameTitle),
        actions: [GameHelpButton(description: loc.gameInstructionsMonomino)],
      ),
      body: Column(
        children: [
          Gaps.h8,
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: AdaptiveButtonBar(
              children: [
                Tooltip(
                  message: loc.submitAnswer,
                  child: ElevatedButton(
                    onPressed: _checking ? null : _checkPath,
                    child: AdaptiveButtonLabel(loc.checkPath),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _restartLevel,
                  icon: const Icon(Icons.restart_alt),
                  label: AdaptiveButtonLabel(loc.replayGameLevel),
                ),
                if (controller.usedSteps > 20)
                  Tooltip(
                    message: loc.hint,
                    child: ElevatedButton(
                      onPressed: () async {
                        final ticket = ++_hintTicket;
                        controller.showHint();
                        setState(() {});
                        await Future.delayed(Duration(seconds: 2));
                        if (!mounted || ticket != _hintTicket) return;
                        controller.clearHint();
                        setState(() {});
                      },
                      child: AdaptiveButtonLabel('${loc.hint} 💡'),
                    ),
                  ),
              ],
            ),
          ),
          Gaps.h16,
          // 本關給的積木
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: SizedBox(
              height: 50,
              child: AnimatedBuilder(
                animation: controller, // ← 監聽 Controller
                builder: (context, _) {
                  final counts = controller.getRemainingCount();
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: counts.entries.map((e) {
                        EnumMonominoTileDirection dir = e.key;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6.0),
                          child: Draggable<Map<String, dynamic>>(
                            data: {
                              'fromRow': null,
                              'fromCol': null,
                              'direction': dir,
                            },
                            feedback: Material(
                              color: Colors.transparent,
                              child: SizedBox(
                                width: 85,
                                height: 36,
                                child: Chip(
                                  padding: EdgeInsets.zero,
                                  label: Icon(arrowIcons[dir], size: 16),
                                  backgroundColor: Colors.orange[300],
                                ),
                              ),
                            ),
                            dragAnchorStrategy: centerDragAnchorStrategy,
                            childWhenDragging: SizedBox(
                              width: 85,
                              child: Chip(
                                padding: EdgeInsets.all(2),
                                labelPadding: EdgeInsets.zero,
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(arrowIcons[dir], size: 18),
                                    SizedBox(width: 4),
                                    Text(
                                      "${counts[dir] ?? 0}",
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.grey[300],
                              ),
                            ),
                            child: Tooltip(
                              message: loc.dragItem,
                              child: SizedBox(
                                width: 85,
                                child: Chip(
                                  padding: EdgeInsets.all(2),
                                  labelPadding: EdgeInsets.zero,
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(arrowIcons[dir], size: 22),
                                      SizedBox(width: 4),
                                      Text(
                                        "${counts[dir] ?? 0}",
                                        style: TextStyle(fontSize: 18),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: Colors.blue[200],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ),
          Gaps.h8,
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                double maxW = constraints.maxWidth - 40;
                double maxH = constraints.maxHeight - 40;

                int rows = controller.level.rows;
                int cols = controller.level.cols;

                // 格子大小
                double tileSize = min(maxW / cols, maxH / rows);

                // 整個棋盤尺寸
                double gridW = tileSize * cols;
                double gridH = tileSize * rows;

                return Padding(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    20,
                  ), // 左16、上0、右16、下16
                  child: Align(
                    alignment: Alignment.topLeft, // 畫布靠上靠左
                    child: InteractiveViewer(
                      panEnabled: true, // 可以拖動
                      scaleEnabled: true, // 可以縮放
                      minScale: 0.5, // 最小縮放
                      maxScale: 3.0, // 最大縮放
                      child: SizedBox(
                        width: gridW,
                        height: gridH,
                        child: GridView.builder(
                          physics: NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                childAspectRatio: 1,
                              ),
                          itemCount: rows * cols,
                          itemBuilder: (context, index) {
                            int r = index ~/ cols;
                            int c = index % cols;
                            return TileWidget(
                              tile: controller.level.board[r][c],
                              row: r,
                              col: c,
                              onDropped: (row, col, fromRow, fromCol, newDir) {
                                controller.placeTile(
                                  row,
                                  col,
                                  fromRow,
                                  fromCol,
                                  newDir,
                                );
                              },
                              size: tileSize,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
