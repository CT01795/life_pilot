import 'package:life_pilot/event/model_event_item.dart';

/// Date-only validation: time-of-day is handled separately by the form.
bool eventEndBeforeStart(DateTime? start, DateTime? end) =>
    start != null &&
    end != null &&
    DateTime(
      end.year,
      end.month,
      end.day,
    ).isBefore(DateTime(start.year, start.month, start.day));

/// Persists a single-day/instant event without a redundant end value.
void normalizeSavedEventDates(EventItem event) {
  for (final item in [event, ...event.subEvents]) {
    final start = item.startDate;
    final end = item.endDate;
    if (start != null && end != null && !end.isAfter(start)) {
      item.endDate = null;
    }
    final startTime = item.startTime;
    final endTime = item.endTime;
    if ((item.endDate == null || item.endDate == start) &&
        startTime != null &&
        endTime != null &&
        !endTime.isAfter(startTime)) {
      item.endTime = null;
    }
  }
}
