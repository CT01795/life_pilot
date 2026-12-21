import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/calendar/model_calendar_week_layout.dart';
import 'package:life_pilot/calendar/model_calendar_day_grouping.dart';
import 'package:life_pilot/calendar/model_calendar_day_lookup.dart';
import 'package:life_pilot/calendar/model_calendar_event_ordering.dart';

class ModelCalendar {
  // ⭐ 新增：每個月的 flat events cache（避免重複展平）
  final Map<String, List<EventItem>> _flatMonthEventsCache = {};
  final Map<String, ModelCalendarWeekLayout> _weekLayouts = {};

  // 月曆快取
  DateTime currentMonth = DateTimeFormatter.dateOnly(DateTime.now());
  // 存放每個月份的「週列表」，避免每次呼叫 getCalendarDays() 都重新計算整個月的日期矩陣。
  final Map<String, List<List<DateTime>>> _weeksCache = {};
  // [事件快取結構]：{年月字串 : Map<週索引, Map<日索引, List<Event>>>}
  final Map<String, Map<int, Map<int, List<EventItem>>>> _cachedEvents = {};

  bool hasMonthSnapshot(String key) => _cachedEvents.containsKey(key);

  /// Null means this month has not been read; an empty list is a snapshot.
  List<EventItem>? monthSnapshot(DateTime month) =>
      _flatMonthEventsCache[month.toMonthKey()];

  List<EventItem> _eventsForMonth(DateTime month) {
    return _flatMonthEventsCache[month.toMonthKey()] ?? const <EventItem>[];
  }

  List<EventWithRow> eventRowsForWeek(DateTime month, int weekIndex) {
    final weeks = getWeeks(month);
    if (weekIndex < 0 || weekIndex >= weeks.length) return const [];
    final key = month.toMonthKey();
    final source = _eventsForMonth(month);
    var layout = _weekLayouts[key];
    if (layout == null || !identical(layout.source, source)) {
      layout = _weekLayouts[key] = ModelCalendarWeekLayout(source);
    }
    return layout.forWeek(weeks[weekIndex].first, weeks[weekIndex].last);
  }

  //--------------------------- 核心方法 ---------------------------
  // 取得完整月曆格子（含上月與下月填充週）
  List<List<DateTime>> getWeeks(DateTime month) {
    final key = month.toMonthKey();
    return _weeksCache.putIfAbsent(key, () {
      final first = DateTime(month.year, month.month, 1).toLocal();
      final last = DateTime(month.year, month.month + 1, 0).toLocal();

      final start = first.subtract(Duration(days: first.weekday % 7));
      final end = last.add(Duration(days: 6 - (last.weekday % 7)));

      List<List<DateTime>> weeks = [];
      List<DateTime> currentWeek = [];

      for (
        DateTime current = start;
        !current.isAfter(end);
        current = current.add(const Duration(days: 1))
      ) {
        currentWeek.add(current);
        if (currentWeek.length == 7) {
          weeks.add(currentWeek);
          currentWeek = [];
        }
      }
      return weeks;
    });
  }

  void cacheMonthEvents(DateTime month, List<EventItem> inEvents) {
    final key = month.toMonthKey();
    _weekLayouts.remove(key);
    final weeks = getWeeks(month);
    final tmp = ModelCalendarDayGrouping.group(weeks: weeks, events: inEvents);
    _cachedEvents[key] = tmp;
    _flatMonthEventsCache[key] = List.unmodifiable(
      {for (final event in inEvents) (event.account, event.id): event}.values,
    );
  }

  void replaceMonthHolidays(DateTime month, List<EventItem> holidays) {
    final key = month.toMonthKey();
    final existing = _flatMonthEventsCache[key];
    if (existing == null) return;
    cacheMonthEvents(
      month,
      ModelCalendarEventOrdering.ordered([
        ...existing.where((event) => !event.isHoliday),
        ...holidays,
      ]),
    );
  }

  /// Includes adjacent grids only when they actually display an affected date.
  Set<String> publishCopiedEvent(EventItem event) {
    final startDate = event.startDate;
    if (startDate == null) return {};
    final start = DateTimeFormatter.dateOnly(startDate);
    final end = DateTimeFormatter.dateOnly(event.endDate ?? startDate);
    final affected = <String>{};
    for (final key in affectedMonthKeys(startDate: start, endDate: end)) {
      final parts = key.split('-');
      final month = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      final weeks = getWeeks(month);
      if (weeks.last.last.isBefore(start) || weeks.first.first.isAfter(end)) {
        continue;
      }
      affected.add(key);
      final rows = _flatMonthEventsCache[key];
      if (rows == null) continue;
      cacheMonthEvents(
        month,
        ModelCalendarEventOrdering.ordered([
          ...rows.where(
            (row) => row.id != event.id || row.account != event.account,
          ),
          event,
        ]),
      );
    }
    return affected;
  }

  // 查詢特定日期的事件
  List<EventItem> getEventsOfDay(DateTime date) =>
      cachedEventsOfDay(date) ?? const [];

  /// Null is not loaded; an empty list is a loaded day with no events.
  List<EventItem>? cachedEventsOfDay(
    DateTime date, {
    bool Function(DateTime)? acceptsMonth,
  }) {
    // Prefer the date's own month, then the existing next/previous fallback
    // order. Each event snapshot must be paired with its own calendar grid.
    for (final month in [
      date,
      DateTime(date.year, date.month + 1),
      DateTime(date.year, date.month - 1),
    ]) {
      if (acceptsMonth?.call(month) == false) continue;
      final grouped = _cachedEvents[month.toMonthKey()];
      if (grouped == null || grouped.isEmpty) continue;
      final events = ModelCalendarDayLookup.find(
        date: date,
        weeks: getWeeks(month),
        eventsByWeek: grouped,
      );
      if (events != null) return events;
    }
    return null;
  }

  /// Update both date ranges before any listener can read the new projection.
  Set<String> publishEditedEvent(EventItem previous, EventItem saved) => {
    ...affectedMonthKeys(
      startDate: previous.startDate,
      endDate: previous.endDate,
    ),
    ...removeEvent(previous),
    ...publishCopiedEvent(saved),
  };

  Set<String> removeEvent(EventItem event) {
    // Keep unrelated rows visible while an obsolete month read is discarded.
    final affected = _flatMonthEventsCache.entries
        .where(
          (entry) => entry.value.any(
            (row) => row.id == event.id && row.account == event.account,
          ),
        )
        .toList(growable: false);
    for (final entry in affected) {
      final rows = List<EventItem>.unmodifiable(
        entry.value.where(
          (row) => row.id != event.id || row.account != event.account,
        ),
      );
      _flatMonthEventsCache[entry.key] = rows;
      _weekLayouts.remove(entry.key);
      final weeks = _weeksCache[entry.key];
      if (weeks != null) {
        _cachedEvents[entry.key] = ModelCalendarDayGrouping.group(
          weeks: weeks,
          events: rows,
        );
      }
    }
    return {for (final entry in affected) entry.key};
  }

  Set<String> updateCompletion(
    String id, {
    bool Function(EventItem)? ownsEvent,
  }) => _updateEvent(
    id,
    (event) => event.isHoliday || ownsEvent?.call(event) == false
        ? event
        : event.copyWith(newIsCompleted: true),
  );

  void updateReminderSettings(
    String id,
    CalendarReminderSettings settings, {
    String? owner,
  }) => _updateEvent(
    id,
    (event) => owner != null && owner != event.account
        ? event
        : event.copyWith(
            newReminderOptions: settings.reminders,
            newRepeatOptions: settings.repeat,
          ),
  );

  Set<String> stopRecurrence(String id, {String? owner}) => _updateEvent(
    id,
    (event) => owner != null && owner != event.account
        ? event
        : event.copyWith(newRepeatOptions: CalendarRepeatRule.once),
  );

  Set<String> _updateEvent(String id, EventItem Function(EventItem) change) {
    List<EventItem> update(List<EventItem> rows) => [
      for (final event in rows) event.id == id ? change(event) : event,
    ];
    final months = <String>{};
    for (final entry in _flatMonthEventsCache.entries.toList()) {
      if (!entry.value.any((event) => event.id == id)) continue;
      months.add(entry.key);
      final parts = entry.key.split('-');
      cacheMonthEvents(
        DateTime(int.parse(parts[0]), int.parse(parts[1])),
        update(entry.value),
      );
    }
    return months;
  }

  void invalidateEventRange({required DateTime? startDate, DateTime? endDate}) {
    for (final key in affectedMonthKeys(
      startDate: startDate,
      endDate: endDate,
    )) {
      evictMonthSnapshot(key);
    }
  }

  void evictMonthSnapshot(String key) {
    _cachedEvents.remove(key);
    _flatMonthEventsCache.remove(key);
    _weekLayouts.remove(key);
  }

  static Iterable<String> affectedMonthKeys({
    required DateTime? startDate,
    required DateTime? endDate,
  }) sync* {
    if (startDate == null && endDate == null) return;

    var first = startDate ?? endDate!;
    var last = endDate ?? startDate!;
    if (last.isBefore(first)) {
      final swap = first;
      first = last;
      last = swap;
    }

    var month = DateTime(first.year, first.month - 1);
    final lastAffectedMonth = DateTime(last.year, last.month + 1);
    while (!month.isAfter(lastAffectedMonth)) {
      yield month.toMonthKey();
      month = DateTime(month.year, month.month + 1);
    }
  }

  void clearAll() {
    _cachedEvents.clear();
    _flatMonthEventsCache.clear();
    _weekLayouts.clear();
    _weeksCache.clear();
  }
}
