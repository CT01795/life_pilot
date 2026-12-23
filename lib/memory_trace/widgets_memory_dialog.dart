import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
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
    final lilac = DashboardNotebookTone.lilac.accent(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: Insets.h6,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Material(
          color: notebookPaper(context),
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: lilac.withValues(alpha: .10),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 2, 6, 2),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(Icons.photo_album_outlined, color: lilac),
                      ),
                      Gaps.w8,
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            loc.memoryTrace,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: loc.close,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(8),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
