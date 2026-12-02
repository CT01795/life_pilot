import 'dart:math';

import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/steam_polyomino/controller_game_steam_polyomino.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/steam_polyomino/model_game_steam_polyomino.dart';
import 'package:life_pilot/game/grammar/page_game_grammar.dart';
import 'package:life_pilot/game/sentence/page_game_sentence.dart';
import 'package:life_pilot/game/speaking/page_game_speaking.dart';
import 'package:life_pilot/game/translation/page_game_translation.dart';
import 'package:life_pilot/game/word_search/page_game_word_search.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/steam_polyomino/widgets_game_steam_polyomino_block.dart';
import 'package:life_pilot/game/steam_polyomino/widgets_game_steam_polyomino_tile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class PageGameSteamPolyomino extends StatefulWidget {
  final String gameId;
  final int gameLevel;
  final ServiceOfflineGame? offline;
  const PageGameSteamPolyomino({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.offline,
  });

  @override
  State<PageGameSteamPolyomino> createState() => _PageGameSteamPolyominoState();
}

class _PageGameSteamPolyominoState extends State<PageGameSteamPolyomino> {
  late ControllerGameSteamPolyomino ctrl;
  bool _checking = false;
  late List<ModelGamePolyominoPipeBlock> waiting;

  // --- 統一縮放比例 ---
  double waitingUnit = 42.0; // 初始化
  bool waitingUnitCalculated = false;

  @override
  void initState() {
    super.initState();
    final levelData = ModelGamePolyominoLevelFactory.generateLevel(
      widget.gameLevel,
    );
    ctrl = ControllerGameSteamPolyomino(
      userName:
          widget.offline?.profile.account ??
          context.read<ControllerAuth>().currentAccount ??
          AuthConstants.guest,
      service: widget.offline ?? ServiceGame(),
      gameId: widget.gameId,
      gameLevel: widget.gameLevel,
      level: levelData,
    );
    waiting = levelData.availableBlocks.map((b) => b.clone()).toList();
    // 初始化時每個水管旋轉一次，強制 build
    for (var b in waiting) {
      b.rotateRight(); // 旋轉一次
      b.rotateRight(); // 如果旋轉一次顯示仍有問題，可以旋轉兩次恢復原方向
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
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
        title: Text(loc.polyominoGameTitle),
        actions: [
          GameHelpButton(description: loc.gameInstructionsPolyomino),
          IconButton(
            icon: Icon(Icons.lightbulb_outline),
            tooltip: loc.hint,
            onPressed: ctrl.showHint,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, cons) {
          final W = cons.maxWidth;

          return Row(
            children: [
              // 左邊水管區 (40%) -----------
              Container(
                width: W * 0.40,
                padding: const EdgeInsets.all(8),
                alignment: Alignment.topRight,
                child: _buildWaitingArea(cons),
              ),

              // 右邊格子畫布 (60%) -----------
              Container(
                width: W * 0.60,
                padding: const EdgeInsets.all(8),
                child: ListenableBuilder(
                  listenable: ctrl,
                  builder: (context, child) => _buildGridArea(cons),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: loc.submitAnswer,
        onPressed: _checking ? null : _checkResult,
        child: const Icon(Icons.check),
      ),
    );
  }

  Future<void> _checkResult() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await _showCheckResult();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
      );
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _showCheckResult() async {
    final loc = AppLocalizations.of(context)!;
    final revision = ctrl.boardRevision;
    final ok = await ctrl.isLevelComplete();
    if (!mounted || revision != ctrl.boardRevision) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? '🎉 ${loc.gamePassed}' : '❌ ${loc.gameFailed}'),
        duration: const Duration(seconds: 1),
      ),
    );

    if (ok) {
      if (widget.offline != null) {
        Navigator.of(context).pop(true);
        return;
      }
      // 強制跳轉到遊戲頁（不能跳過）
      int value = widget.gameLevel % 5;
      value == 0
          ? await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PageGameGrammar(
                  gameId: widget.gameId,
                  gameLevel: -1, //widget.gameLevel,
                ),
              ),
            )
          : value == 4
          ? await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PageGameSpeaking(
                  gameId: widget.gameId,
                  gameLevel: -1, //widget.gameLevel,
                ),
              ),
            )
          : value == 3
          ? await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PageGameTranslation(
                  gameId: widget.gameId,
                  gameLevel: -1, //widget.gameLevel,
                  gameName: "",
                ),
              ),
            )
          : value == 2
          ? await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PageGameSentence(
                  gameId: widget.gameId,
                  gameLevel: -1, //widget.gameLevel,
                ),
              ),
            )
          : await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (context) => PageGameWordSearch(
                  gameId: widget.gameId,
                  gameLevel: -1, //widget.gameLevel,
                ),
              ),
            );
      if (mounted) {
        Navigator.pop(context, true); // 過關 -> 返回上一頁
      }
    }
  }

  Widget _buildWaitingArea(BoxConstraints cons) {
    final loc = AppLocalizations.of(context)!;
    const padding = 16.0;
    final totalW = cons.maxWidth * 0.4 - padding * 3;
    final totalH = cons.maxHeight - padding * 2;

    if (!waitingUnitCalculated && waiting.isNotEmpty) {
      // 計算統一縮放比例，只做一次
      const baseUnit = 42.0;
      final maxBlockWH = max(
        waiting.map((b) => b.width).fold(0, max),
        waiting.map((b) => b.height).fold(0, max),
      );

      // 用寬度計算
      final estCols = (maxBlockWH > 0)
          ? (totalW / (maxBlockWH * baseUnit)).floor().clamp(1, waiting.length)
          : 1;
      final estRows = (waiting.length / estCols).ceil();

      final slotW = totalW / estCols;
      final slotH = totalH / estRows;

      final scales = waiting.map((b) {
        return min(slotW / (b.width * baseUnit), slotH / (b.height * baseUnit));
      }).toList();

      waitingUnit = baseUnit * scales.reduce(min);
      // 加上最小限制
      waitingUnit = waitingUnit.clamp(28, 80);
      waitingUnitCalculated = true; // 記錄已經計算
    }

    // 如果沒有水管，顯示空白佔位格
    if (waiting.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(padding),
        child: Container(
          width: totalW,
          height: totalH,
          color: Colors.grey.shade200,
          child: Center(child: Text(AppLocalizations.of(context)!.noPipes)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(padding),
      child: InteractiveViewer(
        minScale: 0.2,
        maxScale: 3.0,
        boundaryMargin: const EdgeInsets.all(200),
        constrained: false, // ⭐ 讓內容可超出邊界
        child: SizedBox(
          width: totalW, // ⭐ 限制 Wrap 的寬度
          child: Wrap(
            spacing: padding,
            runSpacing: padding,
            alignment: WrapAlignment.center,
            children: waiting.map((b) {
              return Draggable<ModelGamePolyominoDragBlockData>(
                dragAnchorStrategy: childDragAnchorStrategy,
                data: ModelGamePolyominoDragBlockData(
                  block: b,
                  source: EnumPolyominoDragSource.waiting,
                ),
                feedback: PolyominoBlockWidget(
                  block: b,
                  unitSize: waitingUnit,
                  grid: ctrl.grid,
                  showPipe: true,
                ),
                childWhenDragging: const SizedBox.shrink(),
                child: Tooltip(
                  message: loc.dragItem,
                  child: GestureDetector(
                    onTap: () {
                      setState(() => b.rotateRight());
                      // 旋轉時不再重新計算 unitSize
                    },
                    child: PolyominoBlockWidget(
                      block: b,
                      unitSize: waitingUnit,
                      grid: ctrl.grid,
                      showPipe: true,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  // ---------- 右側格子畫布 ----------
  Widget _buildGridArea(BoxConstraints cons) {
    final loc = AppLocalizations.of(context)!;
    final rows = ctrl.levelData.rows;
    final cols = ctrl.levelData.cols;

    final maxW = cons.maxWidth * 0.60 - 16;
    final maxH = cons.maxHeight - 32;

    final cell = (rows > 0 && cols > 0) ? min(maxW / cols, maxH / rows) : 50.0;

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 5.0,
      boundaryMargin: const EdgeInsets.all(100),
      child: Align(
        alignment: Alignment.topLeft, // 靠左對齊
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(rows, (r) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(cols, (c) {
                final tile = ctrl.grid[r][c];
                final block = tile.blockId == null
                    ? null
                    : ctrl.blockById(tile.blockId!);

                return DragTarget<ModelGamePolyominoDragBlockData>(
                  onWillAcceptWithDetails: (_) => true,
                  /*(details) {
                    return ctrl.canPlaceBlock(details.data.block, c, r);
                  },*/
                  onAcceptWithDetails: (details) {
                    setState(() {
                      if (!ctrl.placeBlock(details.data.block, c, r)) {
                        if (!waiting.any(
                          (w) => w.id == details.data.block.id,
                        )) {
                          waiting.add(details.data.block);
                        }
                      } else if (details.data.source ==
                          EnumPolyominoDragSource.waiting) {
                        waiting.removeWhere(
                          (w) => w.id == details.data.block.id,
                        );
                      }
                    });
                  },
                  builder: (_, _, _) {
                    if (block != null) {
                      return Draggable<ModelGamePolyominoDragBlockData>(
                        dragAnchorStrategy: childDragAnchorStrategy,
                        data: ModelGamePolyominoDragBlockData(
                          block: block,
                          source: EnumPolyominoDragSource.grid,
                        ),
                        feedback: PolyominoBlockWidget(
                          block: block,
                          unitSize: cell,
                          grid: ctrl.grid,
                          showPipe: true,
                        ),
                        childWhenDragging: PolyominoTileWidget(
                          tile: tile,
                          size: cell,
                        ),
                        onDragStarted: () =>
                            setState(() => ctrl.removeBlock(block)),
                        onDraggableCanceled: (_, _) {
                          if (!waiting.any((w) => w.id == block.id)) {
                            setState(() => waiting.add(block));
                          }
                        },
                        child: Tooltip(
                          message: loc.dragItem,
                          child: PolyominoTileWidget(tile: tile, size: cell),
                        ),
                      );
                    }
                    return PolyominoTileWidget(tile: tile, size: cell);
                  },
                );
              }),
            );
          }),
        ),
      ),
    );
  }
}
