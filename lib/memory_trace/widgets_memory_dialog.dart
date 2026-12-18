import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> showMemoryDetails({
  required BuildContext context,
  required ControllerMemoryOpening opening,
  required RouteViewScope scope,
  required Future<EventItem> Function() read,
  required Widget Function(BuildContext dialog, EventItem event) builder,
}) => opening.run(
  isCurrent: () => context.mounted && scope.isCurrent(),
  open: () => showDialog<void>(
    context: context,
    barrierColor: const Color.fromARGB(200, 128, 128, 128),
    builder: (dialog) => WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: _WidgetsMemoryDetailLoader(
        read: read,
        builder: (event) => builder(dialog, event),
      ),
    ),
  ),
);

class WidgetsMemoryDialog extends StatelessWidget {
  final EventForecastSource? weather;
  final bool offline;
  final EventViewModel eventViewModel;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onEdit, onDelete;
  final VoidCallback? onOpenLink, onOpenMap;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  const WidgetsMemoryDialog({
    super.key,
    this.weather,
    this.offline = false,
    required this.eventViewModel,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onEdit,
    this.onDelete,
    this.onOpenLink,
    this.onOpenMap,
    this.onOpenSubLink,
  });

  @override
  Widget build(BuildContext context) => _MemoryDialogFrame(
    child: WidgetsMemoryCard(
      weather: weather,
      eventViewModel: eventViewModel,
      offline: offline,
      showFullDescription: true,
      showSubEvents: true,
      onAccounting: onAccounting,
      onPoints: onPoints,
      onCopy: onCopy,
      onEdit: onEdit,
      onDelete: onDelete,
      onOpenLink: onOpenLink,
      onOpenSubLink: onOpenSubLink,
      onOpenMap: onOpenMap,
    ),
  );
}

/// Only callers with a summary instead of full detail use the lazy reader.
class _WidgetsMemoryDetailLoader extends StatefulWidget {
  const _WidgetsMemoryDetailLoader({required this.read, required this.builder});

  final Future<EventItem> Function() read;
  final Widget Function(EventItem) builder;

  @override
  State<_WidgetsMemoryDetailLoader> createState() =>
      _WidgetsMemoryDetailLoaderState();
}

class _WidgetsMemoryDetailLoaderState
    extends State<_WidgetsMemoryDetailLoader> {
  Future<EventItem> _read() => Future.sync(widget.read);
  late Future<EventItem> _detail = _read();

  @override
  Widget build(BuildContext context) => FutureBuilder<EventItem>(
    future: _detail,
    builder: (context, snapshot) {
      if (snapshot.data case final detail?) return widget.builder(detail);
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
