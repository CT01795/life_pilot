import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';

class WidgetsMemoryDialog extends StatelessWidget {
  final ControllerEvent? controllerEvent;
  final EventViewModel eventViewModel;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit, onDelete;
  const WidgetsMemoryDialog({
    super.key,
    required this.controllerEvent,
    required this.eventViewModel,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) => _MemoryDialogFrame(
    child: WidgetsMemoryCard(
      controllerEvent: controllerEvent,
      eventViewModel: eventViewModel,
      offline: controllerEvent == null,
      showFullDescription: true,
      showSubEvents: true,
      onAccounting: onAccounting,
      onPoints: onPoints,
      onCopy: onCopy,
      onEdit: onEdit,
      onDelete: onDelete,
      onOpenLink: controllerEvent == null
          ? null
          : () => controllerEvent!.onOpenLink(eventViewModel),
      onOpenSubLink: controllerEvent?.onOpenLink,
      onOpenMap: controllerEvent == null
          ? null
          : () => controllerEvent!.onOpenMap(eventViewModel),
    ),
  );
}

/// Only callers with a summary instead of full detail use the lazy reader.
class WidgetsMemoryDetailLoader<T extends Object> extends StatefulWidget {
  const WidgetsMemoryDetailLoader({
    super.key,
    required this.read,
    required this.builder,
  });

  final Future<T> Function() read;
  final Widget Function(T) builder;

  @override
  State<WidgetsMemoryDetailLoader<T>> createState() =>
      _WidgetsMemoryDetailLoaderState<T>();
}

class _WidgetsMemoryDetailLoaderState<T extends Object>
    extends State<WidgetsMemoryDetailLoader<T>> {
  Future<T> _read() => Future.sync(widget.read);
  late Future<T> _detail = _read();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _detail,
    builder: (context, snapshot) {
      if (snapshot.data case final T detail) return widget.builder(detail);
      final loc = AppLocalizations.of(context)!;
      final failed =
          snapshot.connectionState == ConnectionState.done && snapshot.hasError;
      return _MemoryDialogFrame(
        child: Material(
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 48, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  loc.memoryTrace,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Gaps.h12,
                if (failed) ...[
                  Text(loc.dashboardLoadFailed),
                  TextButton(
                    onPressed: () {
                      final next = _read();
                      setState(() {
                        _detail = next;
                      });
                    },
                    child: Text(loc.retry),
                  ),
                ] else
                  const SizedBox.square(
                    dimension: 32,
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _MemoryDialogFrame extends StatelessWidget {
  const _MemoryDialogFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: Insets.h6,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Stack(
          children: [
            SingleChildScrollView(child: child),
            PositionedDirectional(
              end: Gaps.w8.width,
              top: Gaps.h8.height,
              child: _buildCloseButton(context: context, loc: loc),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton({
    required BuildContext context,
    required AppLocalizations loc,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            blurRadius: 4,
            offset: const Offset(0, 2),
            color: colorScheme.shadow.withValues(alpha: 0.2),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(Icons.close, color: colorScheme.onSurface),
        tooltip: loc.close,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
