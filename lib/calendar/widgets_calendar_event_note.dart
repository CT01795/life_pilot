import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

/// Formats an existing calendar date range without inferring an end time.
String calendarEventDateLabel(BuildContext context, EventItem event) {
  final loc = AppLocalizations.of(context)!;
  final dates = DateFormat.yMMMd(loc.localeName);
  final start = event.startDate ?? event.endDate;
  final end = event.endDate;
  String? time(TimeOfDay? time) => time?.format(context);
  String stamp(DateTime day, TimeOfDay? value) =>
      [dates.format(day), ?time(value)].join(' ');
  return switch (start) {
    null => [
      loc.ledgerUndated,
      ?time(event.startTime),
      ?time(event.endTime),
    ].join(' · '),
    final day when end != null && !DateUtils.isSameDay(day, end) =>
      '${stamp(day, event.startTime)} – ${stamp(end, event.endTime)}',
    final day => [
      dates.format(day),
      if (event.startTime != null || event.endTime != null)
        [?time(event.startTime), ?time(event.endTime)].join(' – '),
    ].join(' · '),
  };
}

/// Presents the date and times already carried by the calendar row.
class WidgetsCalendarEventNote extends StatelessWidget {
  const WidgetsCalendarEventNote({
    super.key,
    required this.event,
    required this.color,
  });

  final EventItem event;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_outlined, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(calendarEventDateLabel(context, event)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
