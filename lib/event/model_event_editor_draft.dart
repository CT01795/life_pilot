import 'package:collection/collection.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/enum.dart';

typedef EventDraftSchedule = ({
  DateTime? startDate,
  DateTime? endDate,
  TimeOfDay? startTime,
  TimeOfDay? endTime,
});

/// Compares editor input without serializing, sorting, or running save logic.
class EventEditorDraftSnapshot {
  EventEditorDraftSnapshot({
    required Iterable<MapEntry<String, String>> fields,
    required this.schedule,
    required Iterable<EventItem> subEvents,
    required this.repeat,
    required Iterable<CalendarReminderOption> reminders,
    this.cover,
  }) : _fields = {
         // Some fields are registered only when their editor is opened.
         for (final field in fields)
           if (field.value.isNotEmpty) field.key: field.value,
       },
       _subEvents = [
         for (final row in subEvents)
           (
             row.id,
             (
               startDate: row.startDate,
               endDate: row.endDate,
               startTime: row.startTime,
               endTime: row.endTime,
             ),
           ),
       ],
       _reminders = List.of(reminders);

  final Map<String, String> _fields;
  final EventDraftSchedule schedule;
  final List<(String, EventDraftSchedule)> _subEvents;
  final List<CalendarReminderOption> _reminders;
  final CalendarRepeatRule repeat;
  final String? cover;

  bool differsFrom(EventEditorDraftSnapshot other) =>
      schedule != other.schedule ||
      repeat != other.repeat ||
      (cover ?? '') != (other.cover ?? '') ||
      !const ListEquality<CalendarReminderOption>().equals(
        _reminders,
        other._reminders,
      ) ||
      !const ListEquality<(String, EventDraftSchedule)>().equals(
        _subEvents,
        other._subEvents,
      ) ||
      !const MapEquality<String, String>().equals(_fields, other._fields);
}
