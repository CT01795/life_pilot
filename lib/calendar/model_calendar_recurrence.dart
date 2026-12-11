import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';

abstract final class ModelCalendarRecurrence {
  static bool isDue(EventItem source, DateTime day) {
    final start = source.startDate;
    return start != null &&
        !source.isHoliday &&
        source.repeatOptions != CalendarRepeatRule.once &&
        start.year == day.year &&
        start.month == day.month &&
        start.day == day.day;
  }

  static EventItem? next(
    EventItem source,
    DateTime day,
    String Function() newId,
  ) {
    if (!isDue(source, day)) return null;
    final start = source.startDate!;
    final repeat = source.repeatOptions;
    final startNext = repeat.getNextDate(start);
    final delta = DateTime.utc(
      startNext.year,
      startNext.month,
      startNext.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
    DateTime? shift(DateTime? date) => date == null
        ? null
        : DateTime(
            date.year,
            date.month,
            date.day + delta,
            date.hour,
            date.minute,
          );
    EventItem child(EventItem event) => event.copyWith(
      newId: newId(),
      newStartDate: shift(event.startDate),
      newEndDate: shift(event.endDate),
      newIsCompleted: false,
      newSubEvents: event.subEvents.map(child).toList(growable: false),
    );
    return source.copyWith(
      newId: newId(),
      newStartDate: startNext,
      newEndDate: source.endDate == null
          ? null
          : repeat.getNextDate(source.endDate!),
      newIsCompleted: false,
      newSubEvents: source.subEvents.map(child).toList(growable: false),
    );
  }
}
