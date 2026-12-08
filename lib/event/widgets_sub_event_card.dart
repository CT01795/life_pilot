import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/utils/const.dart';

class WidgetsSubEventCard extends StatelessWidget {
  const WidgetsSubEventCard({
    super.key,
    required this.event,
    required this.offline,
    this.onOpenLink,
  });

  final EventViewModel event;
  final bool offline;
  final VoidCallback? onOpenLink;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: Insets.directionalL20T6,
      padding: Insets.all4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '👉 ${event.name}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(event.dateRange),
          if (event.tags.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final tag in event.tags)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: Insets.h8v4,
                      child: Text(
                        tag,
                        style: TextStyle(color: colors.onPrimaryContainer),
                      ),
                    ),
                  ),
              ],
            ),
          if (event.hasLocation) Text(event.locationDisplay),
          if (offline)
            WidgetsOfflineEventReference(event: event)
          else if (onOpenLink != null &&
              event.masterUrl?.trim().isNotEmpty == true)
            WidgetsEventReferenceActions(onLink: onOpenLink),
        ],
      ),
    );
  }
}
