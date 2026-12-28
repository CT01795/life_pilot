import 'dart:math';
import 'dart:ui' as ui;

import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/game/puzzle_map/puzzle_map_assets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/puzzle_map/controller_game_puzzle_map.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/game/puzzle_map/model_game_puzzle_map.dart';
import 'package:life_pilot/game/widgets_puzzle_completion.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_help_button.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PageGamePuzzleMap extends StatefulWidget {
  final String gameId;
  final int gameLevel;
  final ServiceOfflineGame? offline;
  const PageGamePuzzleMap({
    super.key,
    required this.gameId,
    required this.gameLevel,
    this.offline,
  });

  @override
  State<PageGamePuzzleMap> createState() => _PageGamePuzzleMapState();
}

class _PageGamePuzzleMapState extends State<PageGamePuzzleMap> {
  bool showHint = false;
  bool _checking = false;
  late ModelGamePuzzleMap map;
  late int gameSize;
  ui.Image? puzzleImage;
  ControllerGamePuzzleMap? controller;

  @override
  void initState() {
    super.initState();
    gameSize = 4;
    controller = ControllerGamePuzzleMap(
      userName:
          widget.offline?.profile.account ??
          context.read<ControllerAuth>().currentAccount ??
          AuthConstants.guest,
      service: widget.offline ?? ServiceGame(),
      gameId: widget.gameId,
      gameLevel: widget.gameLevel,
    );
    final asset = verifiedPuzzleMaps[widget.gameLevel];
    if (asset == null) return;
    map = ModelGamePuzzleMap(assetPath: asset.path);
    _loadImage(map.assetPath).then((img) {
      if (!mounted) {
        img.dispose();
        return;
      }
      controller!.setGridSize(img.width, img.height, gameSize);
      setState(() {
        puzzleImage = img;
      });
    });
  }

  Future<void> _showCredits(PuzzleMapAsset asset, AppLocalizations loc) async {
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(loc.puzzleMapCredits),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(asset.title),
            Text(asset.author),
            Text(loc.puzzleMapChanges),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(asset.original),
                mode: LaunchMode.externalApplication,
              ),
              child: Text(loc.puzzleMapOriginal),
            ),
            TextButton(
              onPressed: () => launchUrl(
                Uri.parse(PuzzleMapAsset.license),
                mode: LaunchMode.externalApplication,
              ),
              child: const Text(PuzzleMapAsset.licenseName),
            ),
            TextButton(
              onPressed: () async {
                final exporter = context.read<ServiceExportPlatform>();
                try {
                  final data = await DefaultAssetBundle.of(
                    context,
                  ).load(asset.path);
                  await exporter.exportFile(
                    asset.path.split('/').last,
                    data.buffer.asUint8List(
                      data.offsetInBytes,
                      data.lengthInBytes,
                    ),
                  );
                } catch (_) {
                  if (dialog.mounted) {
                    ScaffoldMessenger.of(dialog).showSnackBar(
                      SnackBar(content: Text(loc.puzzleMapDownloadFailed)),
                    );
                  }
                }
              },
              child: Text(loc.puzzleMapDownload),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(loc.close),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    puzzleImage?.dispose();
    super.dispose();
  }

  Future<ui.Image> _loadImage(String path) async {
    final data = await rootBundle.load(path);
    final list = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final codec = await ui.instantiateImageCodec(list);
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => GameExitDetails(
    readScore: () => controller?.score,
    child: _buildGame(context),
  );

  Widget _buildGame(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final asset = verifiedPuzzleMaps[widget.gameLevel];
    if (asset == null) {
      return Scaffold(
        appBar: AppBar(title: Text(loc.puzzleMapTitle)),
        body: Center(child: Text(loc.noData)),
      );
    }
    if (controller == null || puzzleImage == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final ctrl = controller!;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: loc.back,
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.maybePop(context);
          },
        ),
        title: Text(loc.puzzleMapTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: loc.puzzleMapCredits,
            onPressed: () => _showCredits(asset, loc),
          ),
          GameHelpButton(kind: GameHelpKind.puzzleMap),
          IconButton(
            icon: Icon(Icons.lightbulb_outline, color: Colors.white),
            tooltip: loc.hint,
            onPressed: () {
              setState(() {
                showHint = !showHint;
              });
            },
          ),
          PopupMenuButton<int>(
            enabled: !_checking,
            tooltip: loc.difficulty,
            onSelected: (size) {
              setState(() {
                gameSize = size; // 更新 state 中的 gridSize
                controller!.setGridSize(
                  puzzleImage!.width,
                  puzzleImage!.height,
                  gameSize,
                ); // 重新生成 pieces
              });
            },
            itemBuilder: (_) => List.generate(
              7,
              (i) => PopupMenuItem(value: i + 4, child: Text("${i + 4}")),
            ),
            icon: const Icon(Icons.grid_on, color: Colors.white),
          ),
          IconButton(
            icon: const Icon(Icons.check),
            color: Colors.white,
            tooltip: loc.submitAnswer,
            onPressed: _checking ? null : _check,
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          double maxWidth = constraints.maxWidth;
          double maxHeight = constraints.maxHeight;

          late double puzzleWidth;
          late double puzzleHeight;

          if (maxWidth > maxHeight) {
            maxHeight = constraints.maxHeight - 16;
            puzzleHeight = maxHeight;
            puzzleWidth = min(
              maxWidth * 0.75,
              maxHeight * puzzleImage!.width / puzzleImage!.height,
            );

            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Gaps.w24,
                  SizedBox(
                    width: puzzleWidth,
                    height: puzzleHeight,
                    child: _buildPuzzleArea(
                      ctrl,
                      puzzleWidth,
                      puzzleHeight,
                      puzzleImage!,
                    ),
                  ),
                  Gaps.w16,
                  if (showHint)
                    Expanded(
                      child: InteractiveViewer(
                        minScale: 0.2,
                        maxScale: 5.0,
                        boundaryMargin: const EdgeInsets.all(20),
                        child: Center(child: RawImage(image: puzzleImage)),
                      ),
                    ),
                  Gaps.w16,
                ],
              ),
            );
          } else {
            maxWidth = constraints.maxWidth - 16;
            puzzleWidth = maxWidth;
            puzzleHeight = min(
              maxHeight * 0.75,
              maxWidth / puzzleImage!.width * puzzleImage!.height,
            );

            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Gaps.h16,
                  SizedBox(
                    width: puzzleWidth,
                    height: puzzleHeight,
                    child: _buildPuzzleArea(
                      ctrl,
                      puzzleWidth,
                      puzzleHeight,
                      puzzleImage!,
                    ),
                  ),
                  Gaps.h16,
                  if (showHint)
                    Expanded(
                      child: InteractiveViewer(
                        minScale: 0.2,
                        maxScale: 5.0,
                        boundaryMargin: const EdgeInsets.all(20),
                        child: Center(child: RawImage(image: puzzleImage)),
                      ),
                    ),
                  Gaps.h16,
                ],
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildPuzzleArea(
    ControllerGamePuzzleMap ctrl,
    double puzzleWidth,
    double puzzleHeight,
    ui.Image inputImage,
  ) {
    // 計算圖片在容器中的實際顯示區域
    final imageRect0 = _calcImageRectInBox(
      puzzleWidth,
      puzzleHeight,
      inputImage,
    );

    // 想離邊界多遠（像素）
    const double padding = 24;

    final imageRect = imageRect0.deflate(padding);

    // 只使用圖片區域切格子
    final tileWidth = imageRect.width / ctrl.colsCount;
    final tileHeight = imageRect.height / ctrl.rowsCount;

    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, _) {
        return Stack(
          children: ctrl.pieces.map((piece) {
            final row = piece.currentIndex ~/ ctrl.colsCount;
            final col = piece.currentIndex % ctrl.colsCount;
            Offset offset = ctrl.dragOffsets[piece.currentIndex] ?? Offset.zero;

            Widget tileChild = _buildPuzzleImage(
              piece,
              tileWidth,
              tileHeight,
              puzzleImage!,
              ctrl,
            );

            if (piece.currentIndex != piece.correctIndex) {
              // 只有沒完成的拼圖才可拖動
              tileChild = Tooltip(
                message: AppLocalizations.of(context)!.dragItem,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    ctrl.updateDrag(piece, details.delta);
                  },
                  onPanEnd: (details) {
                    ctrl.endDrag(piece, tileWidth, tileHeight);
                  },
                  child: tileChild,
                ),
              );
            }

            tileChild = Stack(
              children: [
                tileChild,
                if (piece.correctIndex != piece.currentIndex)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _GroupBorderPainter(
                          color: Colors.black87,
                          isDashed: false,
                        ),
                      ),
                    ),
                  ),
                if (piece.correctIndex == piece.currentIndex)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          border: Border.all(color: Colors.yellow, width: 3),
                        ),
                        child: Align(
                          alignment: Alignment.bottomRight,
                          child: Icon(
                            Icons.check_circle,
                            color: Colors.green.shade800,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );

            return Positioned(
              left: imageRect.left + col * tileWidth + offset.dx,
              top: imageRect.top + row * tileHeight + offset.dy,
              width: tileWidth,
              height: tileHeight,
              child: tileChild,
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildPuzzleImage(
    ModelGamePuzzlePiece piece,
    double tileWidth,
    double tileHeight,
    ui.Image inputImage,
    ControllerGamePuzzleMap ctrl,
  ) {
    final row = piece.correctIndex ~/ ctrl.colsCount;
    final col = piece.correctIndex % ctrl.colsCount;

    final srcTileW = inputImage.width / ctrl.colsCount;
    final srcTileH = inputImage.height / ctrl.rowsCount;

    return CustomPaint(
      size: Size(tileWidth, tileHeight),
      painter: _PuzzleTilePainter(
        uiImage: inputImage,
        sourceRect: Rect.fromLTWH(
          col * srcTileW,
          row * srcTileH,
          srcTileW,
          srcTileH,
        ),
      ),
    );
  }

  Rect _calcImageRectInBox(double boxWidth, double boxHeight, ui.Image image) {
    final imageRatio = image.width / image.height;
    final boxRatio = boxWidth / boxHeight;

    double drawWidth, drawHeight;

    if (imageRatio > boxRatio) {
      drawWidth = boxWidth;
      drawHeight = boxWidth / imageRatio;
    } else {
      drawHeight = boxHeight;
      drawWidth = boxHeight * imageRatio;
    }

    final dx = (boxWidth - drawWidth) / 2;
    final dy = (boxHeight - drawHeight) / 2;

    return Rect.fromLTWH(dx, dy, drawWidth, drawHeight);
  }

  Future<void> _check() async {
    if (_checking || controller == null) return;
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
    final ctrl = controller!;
    final revision = ctrl.boardRevision;
    final ok = await ctrl.checkResult();
    if (!mounted || revision != ctrl.boardRevision) return;
    await finishPuzzleRound(
      context,
      gameId: widget.gameId,
      level: widget.gameLevel,
      offline: widget.offline,
      gameName: AppLocalizations.of(context)!.puzzleMapTitle,
      result: (score: ok ? ctrl.score : 0, passed: ok),
    );
  }
}

class _PuzzleTilePainter extends CustomPainter {
  final ui.Image uiImage;
  final Rect sourceRect;

  _PuzzleTilePainter({required this.uiImage, required this.sourceRect});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      uiImage,
      sourceRect,
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint(),
    );
  }

  @override
  bool shouldRepaint(covariant _PuzzleTilePainter oldDelegate) =>
      oldDelegate.uiImage != uiImage || oldDelegate.sourceRect != sourceRect;
}

class _GroupBorderPainter extends CustomPainter {
  final Color color;
  final bool isDashed; // 是否虛線

  _GroupBorderPainter({required this.color, this.isDashed = false});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    if (!isDashed) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
    } else {
      // 畫虛線矩形
      const dashWidth = 5.0;
      const dashSpace = 3.0;
      final path = Path()
        ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
      double distance = 0.0;
      for (final metric in path.computeMetrics()) {
        while (distance < metric.length) {
          final next = (distance + dashWidth).clamp(0.0, metric.length);
          canvas.drawPath(metric.extractPath(distance, next), paint);
          distance = next + dashSpace;
        }
        distance = 0.0; // 重置
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isDashed != isDashed;
}
