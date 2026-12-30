import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/controller_memory_photo_picker.dart';
import 'package:life_pilot/memory_trace/model_memory_photo_draft.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class MemoryPhotoDraftCard extends StatefulWidget {
  const MemoryPhotoDraftCard({
    super.key,
    required this.photo,
    required this.busy,
    required this.onPick,
    required this.onRemove,
  });

  final MemoryPhotoDraft photo;
  final bool busy;
  final VoidCallback onPick, onRemove;

  @override
  State<MemoryPhotoDraftCard> createState() => _MemoryPhotoDraftCardState();
}

class _MemoryPhotoDraftCardState extends State<MemoryPhotoDraftCard> {
  int _retryRevision = 0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final paper = notebookPaper(context);
    final ink = DashboardNotebookTone.clay.accent(context);
    final photo = widget.photo;
    return Material(
      color: paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: ink.withValues(alpha: .26)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (photo.hasPhoto)
              _PhotoMat(
                child: WidgetsEventImage(
                  key: ValueKey(_retryRevision),
                  value: photo.value,
                  preserveAspectRatio: true,
                  allowNetwork: photo.allowNetwork && photo.hasReference,
                  offlineThumbnail: photo.offlineThumbnail,
                  hasUnprojectedImage: photo.hasUnprojectedImage,
                  errorPlaceholder: (_) => _PhotoReadFailure(
                    retry: widget.busy
                        ? null
                        : () => setState(() => _retryRevision++),
                  ),
                ),
              )
            else
              _PhotoMat(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Icon(Icons.photo_outlined, color: ink, size: 28),
                      const SizedBox(height: 4),
                      Text(loc.memoryNoPhoto),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: widget.busy ? null : widget.onPick,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(loc.memoryPhotoAdd),
                      ),
                    ],
                  ),
                ),
              ),
            if (photo.hasPhoto) ...[
              const SizedBox(height: 8),
              Text(
                loc.coverPhotoOptional,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: widget.busy ? null : widget.onPick,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(loc.memoryPhotoReplace),
                  ),
                  if (photo.hasReference)
                    TextButton.icon(
                      onPressed: widget.busy ? null : widget.onRemove,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(loc.memoryPhotoRemove),
                    ),
                ],
              ),
            ],
            if (widget.busy)
              LinearProgressIndicator(semanticsLabel: loc.loading),
          ],
        ),
      ),
    );
  }
}

Future<bool?> confirmMemoryPhotoDraft({
  required BuildContext context,
  required RouteViewScope scope,
  required ControllerMemoryPhotoPreview preview,
}) => showProtectedDialog<bool>(
  context: context,
  scope: scope,
  builder: (_) => _MemoryPhotoPreviewDialog(preview: preview, scope: scope),
);

class _MemoryPhotoPreviewDialog extends StatelessWidget {
  const _MemoryPhotoPreviewDialog({required this.preview, required this.scope});

  final ControllerMemoryPhotoPreview preview;
  final RouteViewScope scope;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: preview,
      builder: (context, _) {
        final bytes = preview.bytes;
        return AlertDialog(
          backgroundColor: notebookPaper(context),
          scrollable: true,
          title: Text(loc.memoryPhotoPreviewTitle),
          content: SizedBox(
            width: 400,
            child: _PhotoMat(
              child: preview.loading
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: LinearProgressIndicator(
                        semanticsLabel: loc.loading,
                      ),
                    )
                  : bytes == null
                  ? _PhotoReadFailure(retry: preview.read)
                  : ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .5,
                      ),
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: bytes == null
                  ? null
                  : () {
                      if (scope.isCurrent()) Navigator.pop(context, true);
                    },
              child: Text(loc.memoryPhotoUse),
            ),
          ],
        );
      },
    );
  }
}

class _PhotoMat extends StatelessWidget {
  const _PhotoMat({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: DashboardNotebookTone.clay.accent(context).withValues(alpha: .08),
      borderRadius: BorderRadius.circular(12),
    ),
    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
  );
}

class _PhotoReadFailure extends StatelessWidget {
  const _PhotoReadFailure({required this.retry});

  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.broken_image_outlined),
          const SizedBox(height: 6),
          Text(loc.memoryPhotoReadFailed, textAlign: TextAlign.center),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(loc.retry),
          ),
        ],
      ),
    );
  }
}
