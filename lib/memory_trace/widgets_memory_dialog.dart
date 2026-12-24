import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/event/widgets_event_utils.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/event/widgets_sub_event_card.dart';
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

Future<void> showMemoryDetails({
  required BuildContext context,
  required ControllerMemoryOpening opening,
  required RouteViewScope scope,
  required EventViewModel preview,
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
        preview: preview,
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
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ink = DashboardNotebookTone.clay.accent(context);
    final scope = WidgetsRouteScope.maybeOf(context);
    bool current() => context.mounted && (scope?.isCurrent() ?? true);
    VoidCallback? scoped(VoidCallback? action) => action == null
        ? null
        : () {
            if (current()) action();
          };
    final view = eventViewModel;
    final event = view.event;
    final address = event.location.trim();
    final hasLink = view.masterUrl?.trim().isNotEmpty == true;
    final hasPhoto =
        view.masterGraphUrl?.trim().isNotEmpty == true ||
        (offline &&
            (event.offlineImageThumbnail?.trim().isNotEmpty == true ||
                event.hasUnprojectedImage));
    final edit = view.canDelete ? scoped(onEdit) : null;
    final remove = view.canDelete ? scoped(onDelete) : null;
    final copy = scoped(onCopy);
    final actions = <Widget>[
      if (edit != null)
        MenuItemButton(
          leadingIcon: const Icon(Icons.edit_outlined),
          onPressed: edit,
          child: Text(loc.edit),
        ),
      if (copy != null)
        MenuItemButton(
          leadingIcon: const Icon(Icons.copy_all_outlined),
          onPressed: copy,
          child: Text(loc.copyContent),
        ),
      if (remove != null)
        MenuItemButton(
          leadingIcon: const Icon(Icons.delete_outline),
          style: MenuItemButton.styleFrom(
            foregroundColor: theme.colorScheme.error,
          ),
          onPressed: remove,
          child: Text(loc.delete),
        ),
    ];

    return _MemoryDialogFrame(
      trailing: actions.isEmpty
          ? null
          : MenuAnchor(
              menuChildren: actions,
              builder: (_, menu, _) => IconButton(
                icon: const Icon(Icons.more_horiz),
                tooltip: loc.moreActions,
                onPressed: () {
                  if (!current()) return;
                  if (menu.isOpen) {
                    menu.close();
                  } else {
                    menu.open();
                  }
                },
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MemoryStoryHeading(view: view),
            if (hasPhoto) ...[
              Gaps.h16,
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: WidgetsEventImage(
                  value: view.masterGraphUrl,
                  preserveAspectRatio: true,
                  allowNetwork: !offline,
                  offlineThumbnail: event.offlineImageThumbnail,
                  hasUnprojectedImage: event.hasUnprojectedImage,
                ),
              ),
            ] else ...[
              Gaps.h8,
              Text(loc.memoryNoPhoto, style: theme.textTheme.bodySmall),
            ],
            if (view.description.isNotEmpty) ...[
              Gaps.h16,
              SelectableText(
                view.description,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
              ),
            ],
            if (view.tags.isNotEmpty) ...[
              Gaps.h12,
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [for (final tag in view.tags) Chip(label: Text(tag))],
              ),
            ],
            if (view.hasLocation || hasLink || view.subEvents.isNotEmpty) ...[
              const Divider(height: 28),
              if (address.isNotEmpty)
                Text(
                  address,
                  style: theme.textTheme.titleSmall?.copyWith(color: ink),
                ),
              if (weather case final source? when !offline)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: WidgetsEventWeather(
                    source: source,
                    locationDisplay: view.locationDisplay,
                    eventDate: view.endDate ?? view.firstEventDate,
                    scope: scope,
                  ),
                ),
              if (offline)
                WidgetsOfflineEventReference.schedule(
                  city: event.city,
                  location: address,
                  url: view.masterUrl,
                  isCurrent: current,
                )
              else
                WidgetsEventReferenceActions(
                  onAddress: view.hasLocation ? scoped(onOpenMap) : null,
                  onLink: hasLink ? scoped(onOpenLink) : null,
                ),
              for (final sub in view.subEvents)
                WidgetsSubEventCard(
                  key: ValueKey(sub.id),
                  event: sub,
                  offline: offline,
                  onOpenLink: onOpenSubLink == null
                      ? null
                      : scoped(() => onOpenSubLink!(sub)),
                ),
            ],
            if (onAccounting != null || onPoints != null) ...[
              Gaps.h12,
              Wrap(
                spacing: eventCardActionSpacing,
                runSpacing: eventCardActionSpacing,
                children: [
                  if (onAccounting != null)
                    EventCardActionButton(
                      icon: Icons.currency_exchange,
                      tooltip: loc.accountRecords,
                      onPressed: scoped(onAccounting),
                    ),
                  if (onPoints != null)
                    EventCardActionButton(
                      icon: Icons.stars_rounded,
                      tooltip: loc.pointsRecord,
                      onPressed: scoped(onPoints),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MemoryStoryHeading extends StatelessWidget {
  const _MemoryStoryHeading({required this.view});

  final EventViewModel view;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = DashboardNotebookTone.lilac.accent(context);
    final city = view.event.city.trim();
    final date = view.dateRange.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            view.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (date.isNotEmpty || city.isNotEmpty) ...[
          Gaps.h8,
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (date.isNotEmpty)
                _MemoryStoryStamp(
                  icon: Icons.calendar_month_outlined,
                  label: date,
                  color: ink,
                ),
              if (city.isNotEmpty)
                _MemoryStoryStamp(
                  icon: Icons.place_outlined,
                  label: city,
                  color: ink,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _MemoryStoryStamp extends StatelessWidget {
  const _MemoryStoryStamp({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 16, color: color),
    label: Text(label),
    labelStyle: TextStyle(color: color),
    backgroundColor: color.withValues(alpha: .09),
    side: BorderSide.none,
  );
}

/// Only callers with a summary instead of full detail use the lazy reader.
class _WidgetsMemoryDetailLoader extends StatefulWidget {
  const _WidgetsMemoryDetailLoader({
    required this.preview,
    required this.read,
    required this.builder,
  });

  final EventViewModel preview;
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
      final displayedRead = _detail;
      return _MemoryDialogFrame(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MemoryStoryHeading(view: widget.preview),
              Gaps.h16,
              if (failed) ...[
                Text(loc.dashboardLoadFailed),
                TextButton(
                  onPressed: () {
                    if (_detail != displayedRead ||
                        WidgetsRouteScope.maybeOf(context)?.isCurrent() ==
                            false) {
                      return;
                    }
                    final next = _read();
                    setState(() {
                      _detail = next;
                    });
                  },
                  child: Text(loc.retry),
                ),
              ] else
                const Center(
                  child: SizedBox.square(
                    dimension: 32,
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _MemoryDialogFrame extends StatelessWidget {
  const _MemoryDialogFrame({required this.child, this.trailing});

  final Widget child;
  final Widget? trailing;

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
                      ?trailing,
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
