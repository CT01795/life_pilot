// lib/views/widgets/event/sub_event_card.dart
import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';

class WidgetsCalendarSubCard extends StatelessWidget {
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onOpenLink;
  final EventViewModel event;
  final bool offline;

  const WidgetsCalendarSubCard({
    super.key,
    required this.event,
    this.onTap,
    this.onDelete,
    required this.onOpenLink,
    this.offline = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return Container(
      width: double.infinity,
      margin: Insets.directionalL20T6,
      padding: Insets.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "👉 ${event.name}",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(event.dateRange),
          if (event.tags.isNotEmpty)
            WidgetsCalendarCard.tags(context: context, typeList: event.tags),
          if (event.hasLocation)
            Text(
              event.locationDisplay,
              softWrap: true, // 允許換行
              overflow: TextOverflow.visible, // 文字超過不截斷
              //overflow: TextOverflow.ellipsis,
            ),
          if (offline) WidgetsOfflineEventReference(event: event),
          if (!offline &&
              onOpenLink != null &&
              event.masterUrl?.isNotEmpty == true)
            WidgetsCalendarCard.link(
              context: context,
              text: loc.clickHereToSeeMore,
              onTap: onOpenLink,
            ),
        ],
      ),
    );
  }
}
