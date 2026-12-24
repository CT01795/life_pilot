import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';

typedef CalendarConflictInterval = ({DateTime start, DateTime end});
typedef CalendarScheduleConflict = ({
  String existingName,
  CalendarConflictInterval existing,
  CalendarConflictInterval overlap,
});

typedef CalendarScheduleConflictReport = ({
  String draftName,
  CalendarConflictInterval? draft,
  List<CalendarScheduleConflict> conflicts,
});

/// Uses the same effective intervals for detection and the displayed overlap.
CalendarConflictInterval? calendarConflictInterval(EventItem event) {
  final startDate = event.startDate;
  final startTime = event.startTime;
  if (startDate == null || startTime == null) return null;
  final endDate = event.endDate ?? startDate;
  final start = DateTime(
    startDate.year,
    startDate.month,
    startDate.day,
    startTime.hour,
    startTime.minute,
  );
  final endTime = event.endTime;
  final end = endTime != null
      ? DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          endTime.hour,
          endTime.minute,
        )
      : DateUtils.dateOnly(endDate).isAfter(DateUtils.dateOnly(startDate))
      ? DateUtils.dateOnly(endDate).add(const Duration(days: 1))
      : start.add(const Duration(hours: 1));
  return end.isAfter(start) ? (start: start, end: end) : null;
}

CalendarScheduleConflictReport describeCalendarScheduleConflicts(
  EventItem candidate,
  CalendarConflictInterval? draft,
  Iterable<EventItem> events,
) {
  final conflicts = <CalendarScheduleConflict>[];
  if (draft != null) {
    for (final event in events) {
      if (event.isCompleted || event.id == candidate.id) continue;
      final existing = calendarConflictInterval(event);
      if (existing == null ||
          !draft.start.isBefore(existing.end) ||
          !existing.start.isBefore(draft.end)) {
        continue;
      }
      conflicts.add((
        existingName: event.name,
        existing: existing,
        overlap: (
          start: draft.start.isAfter(existing.start)
              ? draft.start
              : existing.start,
          end: draft.end.isBefore(existing.end) ? draft.end : existing.end,
        ),
      ));
    }
    int minutes(DateTime time) => time.hour * 60 + time.minute;
    conflicts.sort(
      (left, right) =>
          minutes(left.existing.start).compareTo(minutes(right.existing.start)),
    );
  }
  return (
    draftName: candidate.name,
    draft: draft,
    conflicts: List.unmodifiable(conflicts),
  );
}
