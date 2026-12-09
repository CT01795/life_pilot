import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class AccountImageTile extends StatefulWidget {
  const AccountImageTile({
    required this.name,
    required this.loadImage,
    this.changeImage,
    this.loadThumbnail,
    this.imageBytes,
    this.previewScope,
    super.key,
  });
  final String name;
  final Uint8List? imageBytes;
  final Future<Uint8List?> Function() loadImage;
  final Future<void> Function()? changeImage;
  final Future<Uint8List?> Function()? loadThumbnail;
  final RouteViewScope? previewScope;

  @override
  State<AccountImageTile> createState() => _AccountImageTileState();
}

class _AccountImageTileState extends State<AccountImageTile> {
  late Future<Uint8List?> _cover = _loadCover();
  bool _changing = false;

  Future<void> _changeImage() async {
    final change = widget.changeImage;
    if (_changing || change == null) return;
    setState(() => _changing = true);
    try {
      await change();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
        );
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  Future<Uint8List?> _loadCover() async {
    if (widget.imageBytes case final bytes?) return bytes;
    return await widget.loadThumbnail?.call();
  }

  void _openPreview() {
    final scope = widget.previewScope;
    if (scope?.isCurrent() == false) return;
    final name = widget.name;
    final cached = widget.imageBytes;
    final read = widget.loadImage;
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.push(
      protectedDialogRoute<void>(
        context: context,
        scope: scope,
        builder: (_) => _AccountImagePreview(
          name: name,
          loadImage: () async {
            if (scope?.isCurrent() == false) return null;
            final bytes = cached ?? await read();
            return scope?.isCurrent() == false ? null : bytes;
          },
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant AccountImageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.imageBytes, widget.imageBytes)) {
      _cover = _loadCover();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    // Grow smoothly with the device instead of holding every sub-400px phone
    // at 84px. The old hard breakpoint made the image look proportionally
    // smaller as phones approached 400 logical pixels wide.
    final size = (MediaQuery.sizeOf(context).width * 0.25).clamp(92.0, 120.0);
    return SizedBox.square(
      dimension: size,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Tooltip(
              message: loc.previewAccountImage,
              child: InkWell(
                onTap: _openPreview,
                child: FutureBuilder<Uint8List?>(
                  future: _cover,
                  builder: (context, snapshot) {
                    final bytes = widget.imageBytes ?? snapshot.data;
                    final placeholder = Center(
                      child: Text(
                        widget.name.isEmpty ? '' : widget.name.characters.first,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    );
                    return bytes == null
                        ? placeholder
                        : Image.memory(
                            bytes,
                            fit: BoxFit.cover,
                            cacheWidth: 320,
                            errorBuilder: (_, _, _) => placeholder,
                          );
                  },
                ),
              ),
            ),
            if (widget.changeImage != null)
              PositionedDirectional(
                end: 4,
                bottom: 4,
                child: IconButton.filledTonal(
                  tooltip: loc.changeAccountImage,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(32),
                    minimumSize: const Size.square(32),
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: _changing
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.edit_outlined, size: 16),
                  onPressed: _changing ? null : _changeImage,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccountImagePreview extends StatefulWidget {
  const _AccountImagePreview({required this.name, required this.loadImage});
  final String name;
  final Future<Uint8List?> Function() loadImage;

  @override
  State<_AccountImagePreview> createState() => _AccountImagePreviewState();
}

class _AccountImagePreviewState extends State<_AccountImagePreview> {
  late Future<Uint8List?> _image = widget.loadImage();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.name),
      content: FutureBuilder<Uint8List?>(
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          if (snapshot.hasError) {
            return WidgetsLoadError(
              onRetry: () => setState(() => _image = widget.loadImage()),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) return Text(loc.noData);
          return Image.memory(
            bytes,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Text(loc.noData),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.close),
        ),
      ],
    );
  }
}
