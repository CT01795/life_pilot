import 'package:flutter/foundation.dart';
import 'package:life_pilot/event/model_event_item.dart';

/// Null means the saved reminder is no longer the one this retry represents.
Future<bool?> Function()? calendarDeviceReminderRetry({
  required EventItem saved,
  required bool Function() isCurrent,
  required Future<List<EventItem>> Function(DateTime) readDay,
  required Future<bool> Function(EventItem) sync,
}) {
  final day = saved.startDate;
  if (day == null) return null;
  var running = false;
  return () async {
    if (running || !isCurrent()) return null;
    running = true;
    try {
      final rows = await readDay(day);
      if (!isCurrent()) return null;
      for (final row in rows) {
        if (row.id != saved.id ||
            row.account != saved.account ||
            row.startDate != saved.startDate ||
            row.endDate != saved.endDate ||
            row.startTime != saved.startTime ||
            row.endTime != saved.endTime ||
            row.isCompleted != saved.isCompleted ||
            row.repeatOptions != saved.repeatOptions ||
            !setEquals(
              row.reminderOptions.toSet(),
              saved.reminderOptions.toSet(),
            )) {
          continue;
        }
        return await sync(row);
      }
      return null;
    } catch (_) {
      return isCurrent() ? false : null;
    } finally {
      running = false;
    }
  };
}
