import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_account_image_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class AccountImageTile extends StatefulWidget {
  const AccountImageTile({
    required this.name,
    required this.loadImage,
    this.changeImage,
    required this.loadThumbnail,
    this.imageRevision,
    this.previewScope,
    this.capturePreviewTarget,
    this.size,
    super.key,
  });
  final String name;
  final Object? imageRevision;
  final Future<Uint8List?> Function() loadImage;
  final Future<void> Function()? changeImage;
  final Future<Uint8List?> Function() loadThumbnail;
  final RouteViewScope? previewScope;
  final bool Function() Function()? capturePreviewTarget;
  final double? size;

  @override
  State<AccountImageTile> createState() => _AccountImageTileState();
}

class _AccountImageTileState extends State<AccountImageTile> {
  late Future<Uint8List?> _cover = _loadCover();
  Uint8List? _lastCover;
  int _coverRequest = 0;
  bool _coverPending = false;
  bool _changing = false;
  ValueNotifier<bool>? _previewAlive;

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
    final request = ++_coverRequest;
    final scope = widget.previewScope;
    if (scope?.isCurrent() == false) {
      _coverPending = false;
      return null;
    }
    _coverPending = true;
    try {
      final bytes = await widget.loadThumbnail();
      if (mounted && request == _coverRequest && scope?.isCurrent() != false) {
        _lastCover = bytes;
        return bytes;
      }
      return null;
    } finally {
      if (request == _coverRequest) _coverPending = false;
    }
  }

  void _retryCover() {
    if (_coverPending || widget.previewScope?.isCurrent() == false) return;
    final next = _loadCover();
    setState(() {
      _cover = next;
    });
  }

  void _openPreview() {
    if (_previewAlive != null) return;
    final scope = widget.previewScope;
    if (scope?.isCurrent() == false) return;
    final targetCurrent = widget.capturePreviewTarget?.call();
    if (targetCurrent?.call() == false) return;
    final name = widget.name;
    final read = widget.loadImage;
    final navigator = Navigator.of(context, rootNavigator: true);
    final source = ModalRoute.of(context);
    final sourceAlive = ValueNotifier(true);
    _previewAlive = sourceAlive;
    var previewOpen = true;
    source?.popped.then((_) {
      if (previewOpen) sourceAlive.value = false;
    });
    bool current() =>
        mounted &&
        sourceAlive.value &&
        scope?.isCurrent() != false &&
        targetCurrent?.call() != false;
    final preview = protectedDialogRoute<void>(
      context: context,
      scope: (
        changes: Listenable.merge([sourceAlive, scope?.changes]),
        isCurrent: current,
      ),
      builder: (_) => _AccountImagePreview(
        name: name,
        loadImage: () async {
          if (!current()) return null;
          final bytes = await read();
          return current() ? bytes : null;
        },
      ),
    );
    navigator.push(preview).whenComplete(() {
      previewOpen = false;
      if (identical(_previewAlive, sourceAlive)) _previewAlive = null;
    });
    preview.completed.whenComplete(sourceAlive.dispose);
  }

  @override
  void dispose() {
    // An overview can be replaced without popping the enclosing route.
    final alive = _previewAlive;
    if (alive != null) {
      scheduleMicrotask(() {
        if (identical(_previewAlive, alive)) alive.value = false;
      });
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AccountImageTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageRevision != widget.imageRevision) {
      _cover = _loadCover();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    // Grow smoothly with the device instead of holding every sub-400px phone
    // at 84px. The old hard breakpoint made the image look proportionally
    // smaller as phones approached 400 logical pixels wide.
    final size =
        widget.size ??
        (MediaQuery.sizeOf(context).width * 0.25).clamp(92.0, 120.0);
    return SizedBox.square(
      dimension: size,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FutureBuilder<Uint8List?>(
              future: _cover,
              builder: (context, snapshot) {
                final current = widget.previewScope?.isCurrent() != false;
                final bytes = current ? _lastCover : null;
                final placeholder = Center(
                  child: Text(
                    widget.name.isEmpty ? '' : widget.name.characters.first,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Tooltip(
                      message: loc.previewAccountImage,
                      child: InkWell(
                        onTap: _openPreview,
                        child: bytes == null
                            ? placeholder
                            : Image.memory(
                                bytes,
                                fit: BoxFit.cover,
                                cacheWidth: 320,
                                errorBuilder: (_, _, _) => placeholder,
                              ),
                      ),
                    ),
                    if (current &&
                        snapshot.connectionState == ConnectionState.done &&
                        snapshot.hasError)
                      PositionedDirectional(
                        start: 4,
                        bottom: 4,
                        child: IconButton.filledTonal(
                          tooltip: loc.retry,
                          style: IconButton.styleFrom(
                            fixedSize: const Size.square(32),
                            minimumSize: const Size.square(32),
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.refresh, size: 16),
                          onPressed: _retryCover,
                        ),
                      ),
                  ],
                );
              },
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
  late Future<Uint8List?> _image = Future.sync(widget.loadImage);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AccountImageDialog(
      name: widget.name,
      title: loc.previewAccountImage,
      content: FutureBuilder<Uint8List?>(
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          final displayedRead = _image;
          Widget failed() => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(loc.accountImageReadFailed),
              TextButton.icon(
                onPressed: () {
                  if (_image != displayedRead ||
                      WidgetsRouteScope.maybeOf(context)?.isCurrent() ==
                          false) {
                    return;
                  }
                  final next = Future.sync(widget.loadImage);
                  setState(() {
                    _image = next;
                  });
                },
                icon: const Icon(Icons.refresh_rounded),
                label: Text(loc.retry),
              ),
            ],
          );
          if (snapshot.hasError) return failed();
          final bytes = snapshot.data;
          if (bytes == null) {
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.photo_outlined),
              title: Text(loc.accountImageMissing),
            );
          }
          return AccountImagePhoto(
            bytes: bytes,
            errorBuilder: (_, _, _) => failed(),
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
