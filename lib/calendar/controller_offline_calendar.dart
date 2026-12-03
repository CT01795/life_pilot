import 'dart:ui';

import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/service_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerOfflineCalendar extends SafeChangeNotifier {
  ControllerOfflineCalendar(this.records, {this.notifications});
  final ControllerOfflineRecords records;
  final ControllerNotification? notifications;
  final grid = ModelCalendar();
  int _revision = 0;
  bool loading = false;
  Object? error;
  Locale locale = const Locale('zh');

  DateTime get month => grid.currentMonth;
  String get account => records.profile.account;

  Future<void> goTo(DateTime date) async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    final month = DateTime(date.year, date.month);
    final weeks = grid.getWeeks(month);
    grid.currentMonth = month;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final nextEvents = await records.generateDueCalendarRepeats(
        DateTime.now(),
      );
      for (final event in nextEvents) {
        await _syncReminder(event, cancelled: false);
      }
      final start = weeks.first.first;
      final end = weeks.last.last;
      final (rows, holidays) = await (
        records.readCalendarWindow(start, end),
        ServiceCalendar.readDeviceHolidays(
          records.access.profiles.store,
          start,
          DateTime(end.year, end.month, end.day + 1),
          locale,
        ).onError((_, _) => <EventItem>[]),
      ).wait;
      if (notifierDisposed || revision != _revision) return;
      // Keep only the visible projection; account changes create a new model.
      grid.clearAll();
      grid.cacheMonthEvents(
        month,
        ModelCalendar.orderedEvents([...rows, ...holidays]),
      );
    } catch (e) {
      if (!notifierDisposed && revision == _revision) error = e;
    } finally {
      if (!notifierDisposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  // A day from a filler week is still part of the visible month's projection.
  List<EventItem> eventsOfDay(DateTime day) => grid.getEventsOfDay(day);

  Future<void> save(EventItem event, {required bool isNew}) async {
    await records.saveCalendarEvent(event, isNew: isNew);
    await _syncReminder(event, cancelled: event.isCompleted);
  }

  Future<void> complete(EventItem event, bool completed) async {
    await records.save(OfflineRecordKind.calendar, {
      'is_completed': completed,
    }, id: event.id);
    final updated = event.copyWith(newIsCompleted: completed);
    if (!notifierDisposed) {
      final dayRows = grid.eventsForMonth(month);
      if (dayRows.any((row) => row.id == event.id)) {
        grid.cacheMonthEvents(
          month,
          ModelCalendar.orderedEvents([
            for (final row in dayRows)
              row.id == event.id
                  ? row.copyWith(newIsCompleted: completed)
                  : row,
          ]),
        );
        notifyListeners();
      }
    }
    await _syncReminder(updated, cancelled: completed);
  }

  Future<void> delete(EventItem event) async {
    await records.delete(OfflineRecordKind.calendar, event.id);
    await _syncReminder(event, cancelled: true);
  }

  Future<void> _syncReminder(EventItem event, {required bool cancelled}) async {
    final controller = notifications;
    if (controller == null) return;
    try {
      await controller.initialize();
      await controller.cancelAllEventReminders(eventId: event.id);
      if (!cancelled) {
        await controller.scheduleEventReminders(event: event);
      }
    } catch (_) {
      // Device reminders are best-effort; the local write already succeeded.
    }
  }

  @override
  void dispose() {
    _revision++;
    grid.dispose();
    super.dispose();
  }
}
