import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Native WebViews must not compete with enclosing Flutter drag scroll views.
class ScratchWorkspace extends StatelessWidget {
  const ScratchWorkspace({
    super.key,
    required this.editor,
    required this.board,
    this.showEditor = true,
  });

  final Widget editor;
  final Widget board;
  final bool showEditor;
  // Half of the wide Web editor is the palette: 2:1 makes three equal regions.
  static int editorFlexFor({required double width, required bool web}) =>
      web && width >= 600 ? 2 : 1;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final vertical = width + 16 < 600;
          final flex = editorFlexFor(width: width + 16, web: kIsWeb);
          final editorWidth = vertical
              ? width
              : (width - 8).clamp(0.0, width) * flex / (flex + 1);
          final editorHeight = vertical
              ? (height - 8).clamp(0.0, height) / 2
              : height;
          return Stack(
            children: [
              Positioned.fill(
                left: showEditor && !vertical ? editorWidth + 8 : 0,
                top: showEditor && vertical
                    ? (editorHeight + 8).clamp(0.0, height)
                    : 0,
                child: ClipRect(child: board),
              ),
              Positioned(
                width: editorWidth,
                height: editorHeight,
                left: 0,
                top: 0,
                // Leave the exact editor mounted: closing and reopening must
                // not reconstruct the iframe or discard its Blockly draft.
                child: Offstage(
                  offstage: !showEditor,
                  child: ExcludeFocus(
                    excluding: !showEditor,
                    child: ClipRect(child: editor),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
