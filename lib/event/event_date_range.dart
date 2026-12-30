import 'package:flutter/material.dart' show TimeOfDay;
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

/// Keeps the existing form rule: on identical dates an earlier end time is
/// adjusted to the start time. Report the original value for inline feedback.
({TimeOfDay? start, TimeOfDay? end, TimeOfDay? adjustedEndFrom})
eventDraftTimeChange({
  required DateTime? startDate,
  required DateTime? endDate,
  required TimeOfDay? startTime,
  required TimeOfDay? endTime,
  required TimeOfDay picked,
  required bool isStart,
}) {
  final start = isStart ? picked : startTime;
  final end = isStart ? endTime : picked;
  final adjust =
      startDate == endDate &&
      start != null &&
      end != null &&
      start.isAfter(end);
  return (
    start: start,
    end: adjust ? start : end,
    adjustedEndFrom: adjust ? end : null,
  );
}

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
