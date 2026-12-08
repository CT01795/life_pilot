import 'dart:async';
import 'dart:ui';

import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_event_ordering.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/service_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';

class ControllerOfflineCalendar extends SafeChangeNotifier {
  ControllerOfflineCalendar(this.records, {this.notifications});
  final ControllerOfflineRecords records;
  final ControllerNotification? notifications;
  final grid = ModelCalendar();
  int _revision = 0;
  final _completing = <String>{};
  bool isCompleting(String id) => _completing.contains(id);
  bool loading = false;
  Object? error;
  Locale locale = const Locale('zh');

  DateTime get month => grid.currentMonth;
  String get account => records.profile.account;
  bool get canAdd => identical(records.access.active, records.profile);

  Future<List<EventItem>> readEventsForConflict(DateTime day) =>
      records.readCalendarWindow(day, day);

  Future<void> checkTodayReminders(String closeText) async {
    final notification = notifications;
    if (notification == null || notifierDisposed) return;
    final profile = records.profile;
    bool current() =>
        !notifierDisposed &&
        identical(records.access.active, profile) &&
        profile.validAt(DateTime.now());
    try {
      await records.access.confirmActive(profile);
      await notification.initialize();
      if (!current()) return;
      final pending = await notification.pendingReminderEventIds() ?? {};
      if (!current()) return;
      if (pending.isNotEmpty) {
        final completed = await records.completedCalendarIds(pending);
        for (final id in completed) {
          if (!current()) return;
          await notification.cancelAllEventReminders(eventId: id);
        }
      }
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final events = await records.readCalendarWindow(today, today);
      await notification.presentTodayEvents(
        account: account,
        events: events,
        closeText: closeText,
        isCurrent: current,
        pending: pending,
      );
    } catch (error, stackTrace) {
      logger.w(
        'Could not check local calendar reminders',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void>? _visibleRead;

  Future<void> goTo(DateTime date) {
    final read = _loadVisibleMonth(date);
    _visibleRead = read;
    return read.whenComplete(() {
      if (identical(_visibleRead, read)) _visibleRead = null;
    });
  }

  Future<List<EventItem>> _readMonth(DateTime month) async {
    final weeks = grid.getWeeks(month);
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
    return ModelCalendarEventOrdering.ordered([...rows, ...holidays]);
  }

  Future<void> _loadVisibleMonth(DateTime date) async {
    if (notifierDisposed) return;
    final revision = ++_revision;
    final month = DateTime(date.year, date.month);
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
      final rows = await _readMonth(month);
      if (notifierDisposed || revision != _revision) return;
      // Keep only the visible projection; account changes create a new model.
      grid.clearAll();
      grid.cacheMonthEvents(month, rows);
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

  Future<List<EventItem>?> readDayForOpen(DateTime day) async {
    bool active() =>
        !notifierDisposed && identical(records.access.active, records.profile);
    if (!active()) return null;
    final selectedMonth = month;
    final inFlight = _visibleRead;
    if (inFlight != null) await inFlight;
    if (!active() || month != selectedMonth) return null;
    final loaded = grid.cachedEventsOfDay(day);
    if (loaded != null) return loaded;
    if (inFlight != null && error != null) throw error!;
    final target = DateTime(day.year, day.month);
    if (target == selectedMonth) {
      await goTo(target);
      if (!active() || month != selectedMonth) return null;
      if (error != null) throw error!;
      return grid.cachedEventsOfDay(day);
    }
    final revision = _revision;
    final rows = await _readMonth(target);
    if (!active() || revision != _revision) return null;
    grid.cacheMonthEvents(target, rows);
    return grid.cachedEventsOfDay(day) ??
        (throw StateError('Calendar day not loaded'));
  }

  Future<void> save(EventItem event, {required bool isNew}) async {
    await records.saveCalendarEvent(event, isNew: isNew);
    await _syncReminder(event, cancelled: event.isCompleted);
  }

  Future<CalendarReminderSaveResult> saveReminderSettings({
    required EventItem event,
    required CalendarReminderSettings settings,
  }) async {
    bool isCurrent() => !notifierDisposed && canAdd;
    if (!isCurrent() || event.isHoliday) {
      return const CalendarReminderSaveResult(settingsSaved: false);
    }
    final updated = event.copyWith(
      newReminderOptions: settings.reminders,
      newRepeatOptions: settings.repeat,
    );
    try {
      await records.saveCalendarReminders(event.id, settings);
    } catch (error, stackTrace) {
      logger.e(
        'Save local reminder settings failed',
        error: error,
        stackTrace: stackTrace,
      );
      return const CalendarReminderSaveResult(settingsSaved: false);
    }
    var deviceUpdated = false;
    if (isCurrent()) {
      final replaceVisibleRead = loading;
      _revision++;
      if (replaceVisibleRead) {
        loading = false;
        _visibleRead = null;
      }
      grid.updateReminderSettings(event.id, settings);
      notifyListeners();
      if (isCurrent()) {
        try {
          deviceUpdated = await _syncReminder(
            updated,
            cancelled: updated.isCompleted,
          );
        } catch (error, stackTrace) {
          logger.w(
            'Local device reminder update failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      final start = updated.startDate;
      if (isCurrent() &&
          (replaceVisibleRead ||
              (settings.repeat != CalendarRepeatRule.once &&
                  start != null &&
                  DateTimeCompare.isSameDay(DateTime.now(), start)))) {
        unawaited(goTo(month));
      }
    }
    return CalendarReminderSaveResult(
      settingsSaved: true,
      deviceUpdated: deviceUpdated,
    );
  }

  Future<void> complete(EventItem event, bool completed) async {
    if (notifierDisposed || !_completing.add(event.id)) return;
    notifyListeners();
    try {
      await records.save(OfflineRecordKind.calendar, {
        'is_completed': completed,
      }, id: event.id);
      final updated = event.copyWith(newIsCompleted: completed);
      if (!notifierDisposed) {
        grid.updateCompletion(event.id, completed);
        // A read already in flight may have captured data before the write.
        if (loading) {
          unawaited(goTo(month));
        } else {
          notifyListeners();
        }
      }
      await _syncReminder(updated, cancelled: completed);
    } finally {
      _completing.remove(event.id);
      if (!notifierDisposed) notifyListeners();
    }
  }

  Future<void> delete(EventItem event) async {
    await records.delete(OfflineRecordKind.calendar, event.id);
    if (!notifierDisposed &&
        identical(records.access.active, records.profile)) {
      grid.removeEvent(event);
      if (loading) {
        // Replace only a read that could still contain the deleted row.
        unawaited(goTo(month));
      } else {
        _revision++;
        notifyListeners();
      }
    }
    await _syncReminder(event, cancelled: true);
  }

  Future<bool> _syncReminder(EventItem event, {required bool cancelled}) =>
      notifications?.syncEventReminder(
        event: event,
        previousEventId: event.id,
        initializeFirst: true,
        cancelOnly: cancelled,
      ) ??
      Future.value(false);

  @override
  void dispose() {
    _revision++;
    grid.dispose();
    super.dispose();
  }
}
