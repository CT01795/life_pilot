import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/widgets_sub_event_card.dart';
import 'package:life_pilot/event/widgets_event_utils.dart';
import 'package:life_pilot/event/widgets_event_image.dart';

class WidgetsCalendarCard extends StatelessWidget {
  final EventViewModel eventViewModel;
  final VoidCallback? onDelete;
  final VoidCallback? onAccounting;
  final VoidCallback? onPoints;
  final VoidCallback? onCopy;
  final VoidCallback? onOpenMap;
  final VoidCallback? onOpenLink;
  final ValueChanged<EventViewModel>? onOpenSubLink;
  final Widget? trailing;
  final bool offline;
  final EventForecastSource? weather;

  const WidgetsCalendarCard({
    super.key,
    required this.eventViewModel,
    this.onDelete,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    required this.onOpenMap,
    required this.onOpenLink,
    this.onOpenSubLink,
    this.trailing,
    this.offline = false,
    this.weather,
  });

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
          padding: Insets.h8v4,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            border: Border.all(color: colorScheme.primary),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            type,
            style: TextStyle(color: colorScheme.onPrimaryContainer),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    Widget buildHeader() {
      return Row(
        children: [
          if (!offline && weather != null)
            WidgetsEventWeather(
              source: weather!,
              locationDisplay: eventViewModel.locationDisplay,
              eventDate:
                  eventViewModel.endDate ?? eventViewModel.firstEventDate,
            ),
          Gaps.w8,
          Expanded(
            child: Text(
              eventViewModel.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
              softWrap: true, // 允許換行
              overflow: TextOverflow.visible, // 文字超過不截斷
              //overflow: TextOverflow.ellipsis, // 防止文字過長
            ),
          ),
          if (trailing != null)
            Builder(
              builder: (context) {
                // 這裡的 context 已經在 widget 樹內，可以安全使用 Provider
                return trailing!;
              },
            ),
        ],
      );
    }

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 72),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(),
          if (eventViewModel.dateRange.isNotEmpty)
            Text(eventViewModel.dateRange),
          if (eventViewModel.tags.isNotEmpty)
            _tags(context: context, typeList: eventViewModel.tags),
          if (eventViewModel.hasLocation) Text(eventViewModel.locationDisplay),
          if (offline)
            WidgetsOfflineEventReference(event: eventViewModel)
          else
            WidgetsEventReferenceActions(
              onAddress: eventViewModel.hasLocation ? onOpenMap : null,
              onLink: eventViewModel.masterUrl?.trim().isNotEmpty == true
                  ? onOpenLink
                  : null,
            ),
          if (eventViewModel.description.isNotEmpty)
            Text(eventViewModel.description),
          if (eventViewModel.subEvents.isNotEmpty)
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
        ],
      ),
    );

    final container = Container(
      margin: Insets.h8v16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WidgetsEventImage(
            value: eventViewModel.masterGraphUrl,
            preserveAspectRatio: true,
            allowNetwork: !offline,
          ),
          content,
        ],
      ),
    );

    return Stack(
      children: [
        container,
        PositionedDirectional(
          end: Gaps.w16.width,
          bottom: Gaps.h8.height,
          child: Wrap(
            spacing: eventCardActionSpacing,
            children: [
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
              // 🗑 Delete（只有 canDelete）
              if (eventViewModel.canDelete && onDelete != null)
                EventCardActionButton(
                  icon: Icons.delete,
                  color: Theme.of(context).colorScheme.error,
                  tooltip: loc.delete,
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
