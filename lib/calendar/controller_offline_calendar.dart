import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'dart:async';
import 'dart:ui';

import 'package:life_pilot/calendar/controller_calendar_day_request.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_holidays.dart';
import 'package:life_pilot/calendar/model_calendar_event_ordering.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/controller_calendar_reminder_retry.dart';
import 'package:life_pilot/calendar/model_calendar_recurrence.dart';
import 'package:life_pilot/calendar/service_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/utils/extension.dart';

class ControllerOfflineCalendar extends SafeChangeNotifier {
  CalendarMemorySource memorySourceForDay(bool Function() isCurrent) => (
    read: records.calendarMemoryIds,
    idForEvent: (event) => event.id,
    isCurrent: () => !notifierDisposed && canAdd && isCurrent(),
  );

  ControllerOfflineCalendar(this.records, {this.notifications}) {
    records.access.addListener(_onAccessChanged);
  }
  final ControllerOfflineRecords records;
  final ControllerNotification? notifications;
  final grid = ModelCalendar();
  int _revision = 0;
  final _monthMutationRevisions = <String, int>{};
  final _recentMonths = <String>{};
  final _missingHolidays = <String>{};
  bool get visibleHolidaysUnavailable =>
      _missingHolidays.contains(month.toMonthKey());
  Object? _holidayRetry;
  bool get retryingVisibleHolidays => _holidayRetry != null;
  static const _maxMonthSnapshots = 3;
  final _dayRequests = ControllerCalendarDayRequest();
  bool loading = false;
  bool _eventsPending = false;
  bool _eventsRetrying = false;
  bool get visibleEventsLoading => loading && _eventsPending;
  bool get retryingVisibleEvents => visibleEventsLoading && _eventsRetrying;
  Object? error;
  Locale _locale = const Locale('zh');

  void _setLocale(Locale value) {
    if (_locale == value) return;
    _locale = value;
    _clearSnapshots();
  }

  static const firstMonthYear = 1900;
  DateTime get month => grid.currentMonth;
  String get account => records.profile.account;
  bool get canAdd =>
      identical(records.access.active, records.profile) &&
      records.profile.validAt(DateTime.now());

  void _onAccessChanged() {
    if (canAdd) return;
    _clearSnapshots();
    notifyListeners();
  }

  void _clearSnapshots() {
    _dayRequests.invalidate();
    _monthNavigationRevision++;
    _revision++;
    _visibleRead = null;
    _visibleEventsReady = null;
    _holidayRetry = null;
    loading = false;
    error = null;
    _recentMonths.clear();
    _missingHolidays.clear();
    _monthMutationRevisions.clear();
    grid.clearAll();
  }

  Future<bool> refreshAfterCleanup({required bool visible}) async {
    _clearSnapshots();
    if (visible) await goTo(month);
    return !visible || error == null;
  }

  void _touchMonth(String key) {
    _recentMonths
      ..remove(key)
      ..add(key);
  }

  void _cacheMonth(
    DateTime month,
    ({List<EventItem> rows, bool holidaysAvailable}) snapshot,
  ) {
    final key = month.toMonthKey();
    grid.cacheMonthEvents(month, snapshot.rows);
    if (snapshot.holidaysAvailable) {
      _missingHolidays.remove(key);
    } else {
      _missingHolidays.add(key);
    }
    _touchMonth(key);
    if (_recentMonths.length > _maxMonthSnapshots) {
      final evicted = _recentMonths.firstWhere(
        (key) => key != this.month.toMonthKey(),
      );
      _recentMonths.remove(evicted);
      _missingHolidays.remove(evicted);
      grid.evictMonthSnapshot(evicted);
    }
  }

  Future<List<EventItem>> readEventsForConflict(DateTime day) =>
      records.readCalendarWindow(day, day);

  Future<void>? _reminderCheck;

  Future<void> openVisibleMonth(Locale language, {String? reminderCloseText}) {
    _setLocale(language);
    final read = goTo(month);
    if (reminderCloseText != null) {
      unawaited(_startTodayReminderCheck(reminderCloseText));
    }
    return read;
  }

  Future<void> _startTodayReminderCheck(String closeText) async {
    final active = _reminderCheck;
    if (active != null) return active;
    final request = _checkTodayReminders(closeText);
    _reminderCheck = request;
    try {
      await request;
    } finally {
      if (identical(_reminderCheck, request)) _reminderCheck = null;
    }
  }

  Future<void> _checkTodayReminders(String closeText) async {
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
  Future<void>? _visibleEventsReady;
  int _monthNavigationRevision = 0;

  Future<void> goTo(DateTime date) {
    if (notifierDisposed || !canAdd) return Future.value();
    final target = DateTime(date.year, date.month);
    if (month.toMonthKey() != target.toMonthKey()) {
      _monthNavigationRevision++;
      _dayRequests.invalidate();
    }
    grid.currentMonth = target;
    return _startVisibleRead(target);
  }

  /// A retry belongs to the month where the failure was shown, not a new
  /// navigation request. A stale action must not move the calendar back.
  Future<void> Function()? get visibleMonthRetry {
    if (notifierDisposed || !canAdd || loading || error == null) return null;
    final revision = _revision;
    final target = month;
    return () async {
      if (notifierDisposed || !canAdd || loading || revision != _revision) {
        return;
      }
      await _startVisibleRead(target, eventsOnly: true, retrying: true);
    };
  }

  Future<void> _startVisibleRead(
    DateTime target, {
    bool eventsOnly = false,
    bool retrying = false,
  }) {
    final revision = _revision + 1;
    final events = Completer<void>();
    final read = _loadVisibleMonth(
      target,
      eventsOnly: eventsOnly,
      eventsReady: events,
      retrying: retrying,
    );
    if (_revision == revision) {
      _visibleRead = read;
      _visibleEventsReady = events.future;
    }
    return read.whenComplete(() {
      if (identical(_visibleRead, read)) {
        _visibleRead = null;
        _visibleEventsReady = null;
      }
    });
  }

  Future<CalendarHolidaySnapshot> _readHolidays(DateTime start, DateTime end) =>
      ServiceCalendar.readDeviceHolidays(
        records.access.profiles.store,
        start,
        DateTime(end.year, end.month, end.day + 1),
        _locale,
      );

  Future<void> Function()? get visibleHolidayRetry {
    if (notifierDisposed ||
        !canAdd ||
        loading ||
        !visibleHolidaysUnavailable ||
        retryingVisibleHolidays) {
      return null;
    }
    final target = month;
    final revision = _revision;
    return () async {
      if (notifierDisposed ||
          !canAdd ||
          target != month ||
          revision != _revision ||
          loading ||
          !visibleHolidaysUnavailable ||
          retryingVisibleHolidays) {
        return;
      }
      await _retryHolidays(target, revision);
    };
  }

  Future<void> retryVisibleHolidays() async =>
      await visibleHolidayRetry?.call();

  Future<void> _retryHolidays(DateTime target, int revision) async {
    final retry = Object();
    _holidayRetry = retry;
    notifyListeners();
    try {
      await records.access.confirmActive(records.profile);
      if (notifierDisposed || !canAdd || revision != _revision) return;
      final weeks = grid.getWeeks(target);
      final result = await _readHolidays(weeks.first.first, weeks.last.last);
      if (notifierDisposed ||
          !canAdd ||
          revision != _revision ||
          !result.available) {
        return;
      }
      grid.replaceMonthHolidays(target, result.events);
      _missingHolidays.remove(target.toMonthKey());
    } catch (error, stackTrace) {
      logger.w(
        'Could not retry device holidays',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (identical(_holidayRetry, retry)) {
        _holidayRetry = null;
        if (!notifierDisposed) notifyListeners();
      }
    }
  }

  Future<void> _loadVisibleMonth(
    DateTime month, {
    required bool eventsOnly,
    required Completer<void> eventsReady,
    required bool retrying,
  }) async {
    if (notifierDisposed || !canAdd) {
      eventsReady.complete();
      return;
    }
    final revision = ++_revision;
    _holidayRetry = null;
    final key = month.toMonthKey();
    final mutation = _monthMutationRevisions[key];
    final hadSnapshot = grid.hasMonthSnapshot(key);
    final holidaysWereMissing = _missingHolidays.contains(key);
    bool current() => !notifierDisposed && canAdd && revision == _revision;
    if (grid.hasMonthSnapshot(key)) _touchMonth(key);
    loading = true;
    _eventsPending = true;
    _eventsRetrying = retrying;
    error = null;
    notifyListeners();
    try {
      final weeks = grid.getWeeks(month);
      final start = weeks.first.first;
      final end = weeks.last.last;
      final events = Future.sync(() => records.readCalendarWindow(start, end));
      CalendarHolidaySnapshot? holidays;
      var published = false;
      await Future.wait<void>([
        events.then((rows) {
          if (!current() || _monthMutationRevisions[key] != mutation) return;
          final existing = grid.monthSnapshot(month);
          _cacheMonth(month, (
            rows: ModelCalendarEventOrdering.ordered([
              ...rows,
              ...?existing?.where((event) => event.isHoliday),
            ]),
            holidaysAvailable: hadSnapshot && !_missingHolidays.contains(key),
          ));
          if (!eventsOnly && !holidaysWereMissing) _missingHolidays.remove(key);
          published = true;
          _eventsPending = false;
          notifyListeners();
          if (!eventsReady.isCompleted) eventsReady.complete();
        }),
        if (!eventsOnly)
          Future<void>.sync(() async {
            try {
              holidays = await _readHolidays(start, end);
            } catch (e, stack) {
              if (current()) {
                logger.w(
                  'Device holidays unavailable',
                  error: e,
                  stackTrace: stack,
                );
              }
              holidays = (available: false, events: []);
            }
          }),
      ], eagerError: true);
      final result = holidays;
      if (current() && published && result != null) {
        // Never replay the earlier event rows: a save or delete can finish
        // while the independently loaded holidays are still pending.
        if (result.available || result.events.isNotEmpty) {
          grid.replaceMonthHolidays(month, result.events);
        }
        if (result.available) {
          _missingHolidays.remove(key);
        } else {
          _missingHolidays.add(key);
        }
      }
    } catch (e) {
      if (!notifierDisposed &&
          canAdd &&
          revision == _revision &&
          _monthMutationRevisions[key] == mutation) {
        error = e;
      }
    } finally {
      if (!eventsReady.isCompleted) eventsReady.complete();
      if (!notifierDisposed && revision == _revision) {
        loading = false;
        _eventsPending = false;
        notifyListeners();
      }
    }
  }

  Future<void> checkRecurringEvents() async {
    if (notifierDisposed || !canAdd) return;
    try {
      final advances = await records.generateDueCalendarRepeats(DateTime.now());
      if (notifierDisposed || !canAdd || advances.isEmpty) return;
      final affected = <String>{
        for (final advance in advances) ..._monthKeys(advance.source),
        for (final advance in advances)
          ...grid.stopRecurrence(advance.source.id),
        for (final advance in advances)
          ...grid.publishCopiedEvent(advance.next),
      };
      _noteMonthMutation(affected);
      if (loading && affected.contains(month.toMonthKey())) {
        unawaited(goTo(month));
      } else {
        notifyListeners();
      }
      for (final advance in advances) {
        if (notifierDisposed || !canAdd) return;
        await _syncReminder(advance.next, cancelled: false);
      }
    } catch (error, stackTrace) {
      logger.w(
        'Could not check local recurrences',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  // A day from a filler week is still part of the visible month's projection.
  List<EventItem> eventsOfDay(DateTime day) => grid.getEventsOfDay(day);

  bool Function() beginDayOpen() {
    final visible = month;
    return _dayRequests.begin(
      () => !notifierDisposed && canAdd && month == visible,
    );
  }

  Future<List<EventItem>?> readDayForOpen(DateTime day) async {
    bool active() => !notifierDisposed && canAdd;
    if (!active()) return null;
    final cached = grid.cachedEventsOfDay(day);
    if (cached != null) return cached;
    final selectedMonth = month;
    final navigation = _monthNavigationRevision;
    bool sameVisit() =>
        active() &&
        month == selectedMonth &&
        _monthNavigationRevision == navigation;
    final inFlight = _visibleEventsReady;
    if (inFlight != null) await inFlight;
    if (!sameVisit()) return null;
    final loaded = grid.cachedEventsOfDay(day);
    if (loaded != null) return loaded;
    if (inFlight != null && error != null) throw error!;
    final target = DateTime(day.year, day.month);
    if (target == selectedMonth) {
      final refresh = _startVisibleRead(target, eventsOnly: true);
      await (_visibleEventsReady ?? refresh);
      if (!sameVisit()) return null;
      if (error != null) throw error!;
      final events =
          grid.cachedEventsOfDay(day) ??
          (throw StateError('Calendar day not loaded'));
      final weeks = grid.getWeeks(target);
      unawaited(
        _fillDayMonthHolidays(
          target,
          weeks.first.first,
          weeks.last.last,
          _revision,
        ),
      );
      return events;
    }
    final revision = _revision;
    final targetKey = target.toMonthKey();
    final mutationRevision = _monthMutationRevisions[targetKey];
    final weeks = grid.getWeeks(target);
    final start = weeks.first.first;
    final end = weeks.last.last;
    final rows = await records.readCalendarWindow(start, end);
    if (!active() ||
        revision != _revision ||
        mutationRevision != _monthMutationRevisions[targetKey]) {
      return null;
    }
    _cacheMonth(target, (
      rows: ModelCalendarEventOrdering.ordered(rows),
      holidaysAvailable: false,
    ));
    unawaited(_fillDayMonthHolidays(target, start, end, revision));
    return grid.cachedEventsOfDay(day) ??
        (throw StateError('Calendar day not loaded'));
  }

  Future<void> _fillDayMonthHolidays(
    DateTime target,
    DateTime start,
    DateTime end,
    int revision,
  ) async {
    try {
      final holidays = await _readHolidays(start, end);
      if (notifierDisposed ||
          !canAdd ||
          _revision != revision ||
          !grid.hasMonthSnapshot(target.toMonthKey())) {
        return;
      }
      // Merge into the current snapshot, never into the earlier event rows.
      grid.replaceMonthHolidays(target, holidays.events);
      if (holidays.available) _missingHolidays.remove(target.toMonthKey());
      notifyListeners();
    } catch (error, stackTrace) {
      logger.w(
        'Could not fill device holidays for day',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<bool> save(EventItem event, {required bool isNew}) async {
    final result = await saveWithFeedback(event, isNew: isNew);
    return !(await result.issues ?? const []).any(
      (issue) => issue.kind == EditorSaveIssueKind.reminder,
    );
  }

  Future<EditorSaveResult> saveWithFeedback(
    EventItem event, {
    required bool isNew,
  }) async {
    final (:previous, :saved) = await records.saveCalendarEvent(
      event,
      isNew: isNew,
    );
    bool current() => !notifierDisposed && canAdd;
    if (!current()) return const EditorSaveResult();
    final affected = previous == null
        ? grid.publishCopiedEvent(saved)
        : grid.publishEditedEvent(previous, saved);
    final target = month;
    final navigation = _monthNavigationRevision;
    var first = true;
    final refresh = editorSaveReadIssue(
      isCurrent: () =>
          current() &&
          month == target &&
          navigation == _monthNavigationRevision,
      read: () async {
        if (first) {
          first = false;
          await _publishMonthMutation(affected);
          return !affected.contains(target.toMonthKey()) || error == null;
        }
        await visibleMonthRetry?.call();
        return error == null;
      },
    );
    final reminder = () async {
      Future<bool> sync(EventItem event) =>
          _syncReminder(event, cancelled: event.isCompleted);
      var updated = false;
      try {
        updated = await sync(saved);
      } catch (error, stackTrace) {
        logger.w(
          'Saved local event reminder update failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
      if (current() && ModelCalendarRecurrence.isDue(saved, DateTime.now())) {
        unawaited(checkRecurringEvents());
      }
      if (updated || !current()) return null;
      return EditorSaveIssue(
        EditorSaveIssueKind.reminder,
        retry: notifications == null
            ? null
            : calendarDeviceReminderRetry(
                saved: saved,
                isCurrent: current,
                readDay: readEventsForConflict,
                sync: sync,
              ),
      );
    }();
    return EditorSaveResult(
      isCurrent: current,
      issues: (() async => [?(await refresh), ?(await reminder)])(),
    );
  }

  Future<void> _publishMonthMutation(Set<String> affected) async {
    _noteMonthMutation(affected);
    final visible = month;
    final key = visible.toMonthKey();
    final refresh = affected.contains(key) && !grid.hasMonthSnapshot(key);
    notifyListeners();
    if (refresh && !notifierDisposed && canAdd && month == visible) {
      await goTo(visible);
    }
  }

  Iterable<String> _monthKeys(EventItem event) =>
      ModelCalendar.affectedMonthKeys(
        startDate: event.startDate,
        endDate: event.endDate,
      );

  void _noteMonthMutation(Iterable<String> keys) {
    for (final key in keys) {
      _monthMutationRevisions.update(
        key,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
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
      _noteMonthMutation(_monthKeys(event));
      final replaceVisibleRead = loading;
      _revision++;
      if (replaceVisibleRead) {
        loading = false;
        _visibleRead = null;
        _visibleEventsReady = null;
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
      if (isCurrent() && replaceVisibleRead) {
        unawaited(goTo(month));
      }
      if (isCurrent() &&
          ModelCalendarRecurrence.isDue(updated, DateTime.now())) {
        unawaited(checkRecurringEvents());
      }
    }
    return CalendarReminderSaveResult(
      settingsSaved: true,
      deviceUpdated: deviceUpdated,
      retryDeviceUpdate: deviceUpdated || notifications == null || !isCurrent()
          ? null
          : calendarDeviceReminderRetry(
              saved: updated,
              isCurrent: isCurrent,
              readDay: readEventsForConflict,
              sync: (current) =>
                  _syncReminder(current, cancelled: current.isCompleted),
            ),
    );
  }

  /// Reflects the committed local transaction without another write.
  void publishCompletedEvent(String id, {DateTime? start, DateTime? end}) {
    if (notifierDisposed || !canAdd) return;
    final affected = {
      ...ModelCalendar.affectedMonthKeys(startDate: start, endDate: end),
      ...grid.updateCompletion(id),
    };
    _noteMonthMutation(affected);
    if (loading && affected.contains(month.toMonthKey())) {
      unawaited(goTo(month));
    } else {
      notifyListeners();
    }
  }

  Future<EventDeletionResult> delete(EventItem event) async {
    await records.delete(OfflineRecordKind.calendar, event.id);
    if (!notifierDisposed && canAdd) {
      unawaited(
        _publishMonthMutation({
          ...grid.removeEvent(event.copyWith(newAccount: account)),
          ..._monthKeys(event),
          if (event.startDate == null && event.endDate == null)
            month.toMonthKey(),
        }),
      );
    }
    if (notifications == null) return const EventDeletionResult();
    return ControllerNotification.afterReminderCancellation(
      () => _syncReminder(event, cancelled: true),
    );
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
    records.access.removeListener(_onAccessChanged);
    _clearSnapshots();
    super.dispose();
  }
}
