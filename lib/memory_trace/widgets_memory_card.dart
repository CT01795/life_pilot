import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_sub_event_card.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
import 'package:life_pilot/event/widgets_event_utils.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsMemoryCard extends StatelessWidget {
  final EventForecastSource? weather;
  final RouteViewScope? weatherScope;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onOpenLink;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  final VoidCallback? onOpenMap;
  final bool showSubEvents;
  final bool showFullDescription;
  final bool offline;
  final bool Function()? isCurrent;

  const WidgetsMemoryCard({
    super.key,
    this.weather,
    this.weatherScope,
    required this.eventViewModel,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    this.onOpenSubLink,
    this.showSubEvents = true,
    this.showFullDescription = false,
    this.offline = false,
  }) : isCurrent = null;

  /// Both memory lists use the same row identity and stale-action guard.
  WidgetsMemoryCard.summary({
    required this.eventViewModel,
    required this.isCurrent,
    this.weather,
    this.weatherScope,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onOpenMap,
    this.onOpenLink,
    this.offline = false,
  }) : onOpenSubLink = null,
       showFullDescription = false,
       showSubEvents = false,
       super(key: ValueKey(eventViewModel.id));

  @override
  Widget build(BuildContext context) {
    VoidCallback? scoped(VoidCallback? action) => action == null
        ? null
        : () {
            if (context.mounted && (isCurrent?.call() ?? true)) action();
          };
    return _WidgetsMemoryCardBody(
      weather: offline ? null : weather,
      weatherScope: weatherScope,
      eventViewModel: eventViewModel,
      onTap: scoped(onTap),
      onDelete: scoped(onDelete),
      onEdit: scoped(onEdit),
      onAccounting: scoped(onAccounting),
      onPoints: scoped(onPoints),
      onCopy: scoped(onCopy),
      onOpenMap: scoped(onOpenMap),
      onOpenLink: scoped(onOpenLink),
      onOpenSubLink: onOpenSubLink,
      showSubEvents: showSubEvents,
      showFullDescription: showFullDescription,
      compact: isCurrent != null,
      offline: offline,
    );
  }

  static Widget _tags({
    required BuildContext context,
    required List<String>? typeList,
  }) {
    if (typeList == null) {
      return const SizedBox.shrink();
    }
    final lilac = DashboardNotebookTone.lilac.accent(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: typeList.map((type) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: lilac.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            type,
            style: TextStyle(
              color: lilac,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _WidgetsMemoryCardBody extends StatelessWidget {
  final EventForecastSource? weather;
  final RouteViewScope? weatherScope;
  final EventViewModel eventViewModel;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onOpenMap;
  final VoidCallback? onOpenLink;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  final bool showSubEvents;
  final bool showFullDescription;
  final bool compact;
  final bool offline;

  const _WidgetsMemoryCardBody({
    required this.weather,
    required this.weatherScope,
    required this.eventViewModel,
    this.onTap,
    this.onDelete,
    this.onEdit,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    required this.onOpenSubLink,
    this.showSubEvents = true,
    this.showFullDescription = false,
    required this.compact,
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final loc = AppLocalizations.of(context)!;
    final clay = DashboardNotebookTone.clay.accent(context);
    final lilac = DashboardNotebookTone.lilac.accent(context);
    final paper = notebookPaper(context);
    final event = eventViewModel.event;
    final showDateStamp =
        compact &&
        (eventViewModel.startDate != null || eventViewModel.endDate != null) &&
        eventViewModel.dateRange.trim().isNotEmpty;
    final hasPhoto =
        eventViewModel.masterGraphUrl?.trim().isNotEmpty == true ||
        (offline &&
            (event.offlineImageThumbnail?.trim().isNotEmpty == true ||
                event.hasUnprojectedImage));
    Widget buildHeader() {
      return Row(
        children: [
          if (weather case final source?)
            WidgetsEventWeather(
              source: source,
              locationDisplay: eventViewModel.locationDisplay,
              eventDate:
                  eventViewModel.endDate ?? eventViewModel.firstEventDate,
              scope: weatherScope,
            ),
          Expanded(
            child: Text(
              eventViewModel.name,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right, color: lilac),
        ],
      );
    }

    Widget infoRow(IconData icon, String text, {VoidCallback? onTap}) {
      final row = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: clay),
              Gaps.w8,
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return onTap == null ? row : Tooltip(message: loc.openMap, child: row);
    }

    final actions = <Widget>[
      if (onCopy != null)
        EventCardActionButton(
          icon: Icons.copy_all_outlined,
          tooltip: loc.copyContent,
          onPressed: onCopy,
        ),
      if (onAccounting != null)
        EventCardActionButton(
          icon: Icons.currency_exchange,
          tooltip: loc.accountRecords,
          onPressed: onAccounting,
        ),
      if (onPoints != null)
        EventCardActionButton(
          icon: Icons.stars_rounded,
          tooltip: loc.pointsRecord,
          onPressed: onPoints,
        ),
      if (eventViewModel.canDelete && onEdit != null)
        EventCardActionButton(
          icon: Icons.edit_outlined,
          tooltip: loc.edit,
          onPressed: onEdit,
        ),
      if (eventViewModel.canDelete && onDelete != null)
        EventCardActionButton(
          icon: Icons.delete,
          color: colorScheme.error,
          tooltip: loc.delete,
          onPressed: onDelete,
        ),
    ];
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDateStamp || !hasPhoto)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: clay.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        showDateStamp
                            ? Icons.calendar_month_rounded
                            : Icons.notes_rounded,
                        size: 16,
                        color: clay,
                      ),
                      if (showDateStamp) ...[
                        Gaps.w8,
                        Flexible(
                          child: Text(
                            eventViewModel.dateRange,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: clay,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          if (!compact && eventViewModel.dateRange.isNotEmpty)
            infoRow(Icons.calendar_month_rounded, eventViewModel.dateRange),
          buildHeader(),
          if (eventViewModel.hasLocation)
            infoRow(
              Icons.place_rounded,
              eventViewModel.locationDisplay,
              onTap: offline ? null : onOpenMap,
            ),
          if (offline && eventViewModel.hasLocation)
            WidgetsOfflineEventReference.schedule(
              city: eventViewModel.event.city,
              location: eventViewModel.event.location,
            ),
          if (eventViewModel.tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: WidgetsMemoryCard._tags(
                context: context,
                typeList: eventViewModel.tags,
              ),
            ),
          if (eventViewModel.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                eventViewModel.description,
                maxLines: showFullDescription ? null : 4,
                overflow: showFullDescription
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: hasPhoto
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.onSurface,
                  height: 1.55,
                ),
              ),
            ),
          if (!offline &&
              onOpenLink != null &&
              eventViewModel.masterUrl?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: TextButton.icon(
                onPressed: onOpenLink,
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(loc.clickHereToSeeMore),
              ),
            ),
          if (offline && eventViewModel.masterUrl?.trim().isNotEmpty == true)
            WidgetsOfflineEventReference.schedule(
              url: eventViewModel.masterUrl,
            ),
          if (showSubEvents && eventViewModel.subEvents.isNotEmpty)
            Column(
              children: [
                for (final sub in eventViewModel.subEvents)
                  WidgetsSubEventCard(
                    key: ValueKey(sub.id),
                    event: sub,
                    offline: offline,
                    onOpenLink: onOpenSubLink == null
                        ? null
                        : () => onOpenSubLink!(sub),
                  ),
              ],
            ),
          if (!compact && actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: eventCardActionSpacing,
                  runSpacing: eventCardActionSpacing,
                  children: actions,
                ),
              ),
            ),
        ],
      ),
    );

    return Card(
      margin: compact
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6)
          : EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: lilac.withValues(alpha: .24)),
      ),
      color: Color.alphaBlend(
        clay.withValues(alpha: hasPhoto ? 0 : .045),
        paper,
      ),
      elevation: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasPhoto)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: WidgetsEventImage(
                        value: eventViewModel.masterGraphUrl,
                        preserveAspectRatio: true,
                        allowNetwork: !offline,
                        offlineThumbnail: event.offlineImageThumbnail,
                        hasUnprojectedImage: event.hasUnprojectedImage,
                      ),
                    ),
                  ),
                content,
                if (compact && actions.isNotEmpty)
                  _MemoryCardActions(actions: actions),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps secondary actions in this row, with no extra route or record read.
class _MemoryCardActions extends StatefulWidget {
  const _MemoryCardActions({required this.actions});
  final List<Widget> actions;

  @override
  State<_MemoryCardActions> createState() => _MemoryCardActionsState();
}

class _MemoryCardActionsState extends State<_MemoryCardActions> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Tooltip(
            message: _expanded ? loc.collapseSection : loc.moreActions,
            excludeFromSemantics: true,
            child: TextButton.icon(
              icon: Icon(_expanded ? Icons.expand_less : Icons.more_horiz),
              label: Text(_expanded ? loc.collapseSection : loc.moreActions),
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
          ),
          if (_expanded)
            Wrap(
              spacing: eventCardActionSpacing,
              runSpacing: eventCardActionSpacing,
              children: widget.actions,
            ),
        ],
      ),
    );
  }
}
