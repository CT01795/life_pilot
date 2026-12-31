import 'dart:ui';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/model_calendar_holidays.dart';
import 'package:life_pilot/calendar/service_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/utils/logger.dart';

/// Reads event/holiday data without owning UI state or month caches.
class ServiceCalendarMonth {
  final ServiceEvent _events;
  final Future<CalendarHolidaySnapshot> Function(DateTime, DateTime, Locale)
  _holidays;
  final Future<CalendarHolidaySnapshot> Function(DateTime, DateTime, Locale)
  _freshHolidays;

  ServiceCalendarMonth({
    ServiceEvent? serviceEvent,
    Future<List<EventItem>> Function(DateTime, DateTime, Locale)? holidays,
  }) : _events = serviceEvent ?? ServiceEvent(),
       _holidays = _holidayReader(holidays),
       _freshHolidays = holidays == null
           ? ((start, end, locale) =>
                 ServiceCalendar.fetchHolidays(start, end, locale, force: true))
           : _holidayReader(holidays);

  static Future<CalendarHolidaySnapshot> Function(DateTime, DateTime, Locale)
  _holidayReader(
    Future<List<EventItem>> Function(DateTime, DateTime, Locale)? holidays,
  ) {
    if (holidays == null) return ServiceCalendar.fetchHolidays;
    return (start, end, locale) async =>
        (available: true, events: await holidays(start, end, locale));
  }

  Future<CalendarHolidaySnapshot> loadHolidays(
    ModelCalendarMonthQuery query,
  ) async {
    final start = query.start.subtract(const Duration(days: 2));
    final end = query.end.add(const Duration(days: 2));
    return _holidays(start, end, query.locale);
  }

  Future<CalendarHolidaySnapshot> loadFreshHolidays(
    ModelCalendarMonthQuery query,
  ) => _freshHolidays(
    query.start.subtract(const Duration(days: 2)),
    query.end.add(const Duration(days: 2)),
    query.locale,
  );

  Future<List<EventItem>> loadEvents(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
  }) async {
    if (shouldContinue?.call() == false) return [];
    return await _readEvents(query, shouldContinue) ?? [];
  }

  Future<List<EventItem>?> _readEvents(
    ModelCalendarMonthQuery query,
    bool Function()? shouldContinue,
  ) => _events.getEvents(
    tableName: query.tableName,
    dateS: query.start,
    dateE: query.end,
    inputUser: query.account,
    storageLocation: query.storage,
    shouldContinue: shouldContinue,
  );

  Future<List<EventItem>> loadMonth(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
    void Function(List<EventItem>)? onEventsReady,
    void Function(bool available)? onHolidayStatus,
  }) async {
    if (shouldContinue?.call() == false) return [];
    var reading = true;
    bool isActive() => reading && shouldContinue?.call() != false;
    try {
      final results = await Future.wait<List<EventItem>?>([
        // Register both branches even if a service throws before returning a
        // Future, so a sibling's late error is always observed by Future.wait.
        Future<List<EventItem>?>.sync(() {
          if (!isActive()) return null;
          return _readEvents(query, isActive);
        }).then((events) {
          if (isActive()) {
            onEventsReady?.call(events ?? []);
          }
          return events;
        }),
        Future<List<EventItem>>.sync(() async {
          if (!isActive()) return [];
          try {
            final snapshot = await loadHolidays(query);
            if (isActive()) onHolidayStatus?.call(snapshot.available);
            return snapshot.events;
          } catch (error, stack) {
            if (isActive()) {
              logger.w(
                'Calendar holidays unavailable',
                error: error,
                stackTrace: stack,
              );
              onHolidayStatus?.call(false);
            }
            return [];
          }
        }),
      ], eagerError: true);
      if (shouldContinue?.call() == false) return [];
      return [...?results[0], ...?results[1]];
    } catch (error, stackTrace) {
      if (shouldContinue?.call() != false) {
        logger.e(
          'Calendar month load failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    } finally {
      // Already-sent reads cannot be cancelled here. Close progressive
      // publication and service pagination after either completion or failure.
      reading = false;
    }
  }
}
