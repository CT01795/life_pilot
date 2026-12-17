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
    final colorScheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: typeList.map((type) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            type,
            style: TextStyle(
              color: colorScheme.onPrimaryContainer,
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
    required this.offline,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final loc = AppLocalizations.of(context)!;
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
          Gaps.w8,
          Expanded(
            child: Text(
              eventViewModel.name,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                height: 1.25,
                color: colorScheme.onSurface,
              ),
              softWrap: true, // 允許換行
              overflow: TextOverflow.visible, // 文字超過不截斷
              //overflow: TextOverflow.ellipsis, // 防止文字過長
            ),
          ),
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
              Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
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
          color: Colors.redAccent,
          tooltip: loc.delete,
          onPressed: onDelete,
        ),
    ];
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(),
          Gaps.h12,
          if (eventViewModel.dateRange.isNotEmpty)
            infoRow(Icons.calendar_month_rounded, eventViewModel.dateRange),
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
                style: TextStyle(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.45,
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
          if (actions.isNotEmpty)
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

    final container = Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      color: colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      elevation: 1.5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WidgetsEventImage(
            value: eventViewModel.masterGraphUrl,
            preserveAspectRatio: true,
            allowNetwork: !offline,
            offlineThumbnail: eventViewModel.event.offlineImageThumbnail,
            hasUnprojectedImage: eventViewModel.event.hasUnprojectedImage,
          ),
          content,
        ],
      ),
    );

    return GestureDetector(onTap: onTap, child: container);
  }
}
