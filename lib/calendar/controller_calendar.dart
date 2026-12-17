import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar_day_request.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_recurrence.dart';
import 'package:life_pilot/calendar/repository_calendar_recurrence.dart';
import 'package:life_pilot/calendar/repository_local_calendar_reminders.dart';
import 'package:life_pilot/calendar/model_calendar_event_ordering.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/event/service_event_transfer.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/event/service_event_tracking.dart';
import 'package:life_pilot/utils/app_navigator.dart' as app_navigator;
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:life_pilot/utils/model_weather_forecast_window.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/network_availability.dart';
import 'package:life_pilot/utils/service/service_notification/notification_overlay.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/supabase.dart';

class ControllerCalendar extends SafeChangeNotifier {
  final EventTrackingService _tracking;
  final Future<bool> Function() _networkAvailable;
  late ModelCalendar _modelCalendar;
  late ServiceEvent _serviceEvent;
  late final ServiceCalendarMonth _monthLoader;
  late ControllerNotification _controllerNotification;
  late ServiceWeather _serviceWeather;
  ControllerAuth? auth;
  late ProviderLocale _localeProvider;
  late String _tableName;
  late String _toTableName;
  String closeText;
  Locale? _lastLocale;
  ({Object scope, Future<void> request})? _completedReminderSync;

  // ------------------------
  // 狀態
  // ------------------------
  final Map<String, int> _reloadTokensByMonth = {};
  final Set<String> _previewMonths = {};
  final _missingHolidays = <String>{};
  final _holidayRetries = <String, Object>{};
  ({String key, int token, bool loading, bool failed})? _monthFeedback;
  int _dataGeneration = 0;
  String? _dataScopeKey;
  RefreshRequestCoordinator _monthLoads = RefreshRequestCoordinator();
  DateTime? _requestedMonth;

  late ServiceEventTransfer _serviceEventTransfer;

  // ------------------------
  // Getter / Setter
  // ------------------------

  // 給 PageView 初始用的基準年月
  DateTime get currentMonth => _modelCalendar.currentMonth;
  set currentMonth(DateTime value) {
    _modelCalendar.currentMonth = value;
  }

  List<EventItem> get events => _modelCalendar.events;

  ({bool loading, bool failed}) get visibleMonthLoad {
    final feedback = _monthFeedback;
    return feedback != null && feedback.key == currentMonth.toMonthKey()
        ? (loading: feedback.loading, failed: feedback.failed)
        : (loading: false, failed: false);
  }

  bool get visibleHolidaysUnavailable =>
      _missingHolidays.contains(currentMonth.toMonthKey());
  bool get retryingVisibleHolidays =>
      _holidayRetries.containsKey(currentMonth.toMonthKey());

  ModelCalendarMonthQuery _monthQuery(DateTime month) {
    final weeks = _modelCalendar.getWeeks(month);
    return ModelCalendarMonthQuery(
      month: month,
      start: weeks.first.first,
      end: weeks.last.last,
      account: auth?.currentAccount,
      storage: auth?.preferredStorage,
      locale: _localeProvider.locale,
      tableName: _tableName,
    );
  }

  Future<void> retryVisibleHolidays() async {
    final month = currentMonth;
    final key = month.toMonthKey();
    if (notifierDisposed ||
        visibleMonthLoad.loading ||
        !visibleHolidaysUnavailable ||
        retryingVisibleHolidays) {
      return;
    }
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final monthToken = _reloadTokensByMonth[key];
    final token = Object();
    _holidayRetries[key] = token;
    notifyListeners();
    try {
      final result = await _monthLoader.loadHolidays(_monthQuery(month));
      if (!_isCurrentDataScope(generation, scope) ||
          _reloadTokensByMonth[key] != monthToken) {
        return;
      }
      if (result.available) {
        _modelCalendar.replaceMonthHolidays(month, result.events);
        _missingHolidays.remove(key);
      }
    } catch (error, stackTrace) {
      logger.w(
        'Calendar holiday retry failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (identical(_holidayRetries[key], token)) {
        _holidayRetries.remove(key);
        if (!notifierDisposed) notifyListeners();
      }
    }
  }

  Future<void> retryVisibleMonth() async {
    if (visibleMonthLoad.loading) return;
    try {
      await reloadEvents(month: currentMonth);
    } catch (_) {
      // The foreground read reports its failure through visibleMonthLoad.
    }
  }

  void invalidateEventCache({required DateTime? startDate, DateTime? endDate}) {
    final keys = ModelCalendar.affectedMonthKeys(
      startDate: startDate,
      endDate: endDate,
    );
    _invalidateMonthReads(keys);
    _previewMonths.removeAll(keys);
    _modelCalendar.invalidateEventRange(startDate: startDate, endDate: endDate);
  }

  void _invalidateMonthReads(Iterable<String> keys) {
    for (final key in keys) {
      final token = _reloadTokensByMonth[key];
      if (token != null) _reloadTokensByMonth[key] = token + 1;
      if (_monthFeedback?.key == key) _monthFeedback = null;
    }
  }

  static final DateTime _baseDate = DateTime(1911, 1);
  int get pageIndex =>
      (currentMonth.year - _baseDate.year) * 12 +
      (currentMonth.month - _baseDate.month);

  // ------------------------
  // 建構子
  // ------------------------
  ControllerCalendar({
    required ModelCalendar modelCalendar,
    required ServiceEvent serviceEvent,
    required this.auth,
    required ControllerNotification controllerNotification,
    required ServiceWeather serviceWeather,
    required ProviderLocale localeProvider,
    required String tableName,
    required String toTableName,
    required this.closeText,
    EventTrackingService? eventTracking,
    ServiceCalendarMonth? monthLoader,
    Future<bool> Function()? networkAvailable,
  }) : _tracking = eventTracking ?? EventTrackingService(),
       _networkAvailable = networkAvailable ?? hasNetworkConnection {
    _modelCalendar = modelCalendar;
    _serviceEvent = serviceEvent;
    _monthLoader =
        monthLoader ?? ServiceCalendarMonth(serviceEvent: serviceEvent);
    _controllerNotification = controllerNotification;
    _serviceWeather = serviceWeather;
    _localeProvider = localeProvider;
    _lastLocale = localeProvider.locale;
    _tableName = tableName;
    _toTableName = toTableName;
    _dataScopeKey = _currentDataScopeKey(auth);

    localeProvider.addListener(_handleLocaleChange);

    _serviceEventTransfer = ServiceEventTransfer(
      currentAccount: auth?.currentAccount ?? '',
      serviceEvent: serviceEvent,
    );
  }
  void _handleLocaleChange() {
    if (notifierDisposed || _lastLocale == _localeProvider.locale) return;
    _lastLocale = _localeProvider.locale;
    clearAll();
    unawaited(retryVisibleMonth());
  }

  void updateLocalization(AppLocalizations loc) {
    closeText = loc.close;
    notifyListeners();
  }

  void updateAuth(ControllerAuth value) {
    final nextScope = _currentDataScopeKey(value);
    auth = value;
    if (_dataScopeKey == nextScope) return;
    _dataScopeKey = nextScope;
    _serviceEventTransfer = ServiceEventTransfer(
      currentAccount: value.currentAccount ?? '',
      serviceEvent: _serviceEvent,
    );
    clearAll(notify: false);
  }

  String _currentDataScopeKey(ControllerAuth? value) =>
      '${normalizeText(value?.currentAccount)}|'
      '${value?.preferredStorage.name ?? ''}';

  bool _isCurrentDataScope(int generation, String scope) =>
      !notifierDisposed &&
      generation == _dataGeneration &&
      scope == _currentDataScopeKey(auth);

  Future<void> init({bool Function()? isViewCurrent}) async {
    final scope = captureCalendarMemoryScope();
    bool current() => scope() && (isViewCurrent?.call() ?? true);
    if (!current()) return;
    await goToMonth(month: currentMonth);
    if (!current()) return;
    unawaited(checkRecurringEvents());
    notifyListeners();
    await syncCompletedEventReminders();
    if (current()) await _showTodayNotifications(current);
  }

  // ------------------------
  // 核心事件載入與刷新
  // ------------------------
  Future<void> reloadEvents({bool notify = true, DateTime? month}) async {
    if (notifierDisposed) return;
    final requestGeneration = _dataGeneration;
    final requestScope = _currentDataScopeKey(auth);
    final targetMonth = DateTimeFormatter.monthOnly(month ?? currentMonth);
    final monthKey = targetMonth.toMonthKey();
    final activeRead = _monthFeedback;
    if (!notify && activeRead?.key == monthKey && activeRead?.loading == true) {
      // A background read must not supersede the visible read of the same key.
      return;
    }
    final myToken = (_reloadTokensByMonth[monthKey] ?? 0) + 1;
    _reloadTokensByMonth[monthKey] = myToken;
    bool isCurrent() =>
        _isCurrentDataScope(requestGeneration, requestScope) &&
        _reloadTokensByMonth[monthKey] == myToken;
    final showProgress = notify && currentMonth.toMonthKey() == monthKey;
    final hadSnapshot = _modelCalendar.hasMonthSnapshot(monthKey);
    if (showProgress) {
      _monthFeedback = (
        key: monthKey,
        token: myToken,
        loading: true,
        failed: false,
      );
      notifyListeners();
    }
    var failed = false;
    var holidaysAvailable = true;
    try {
      if (!isCurrent()) return;
      final result = await _monthLoader.loadMonth(
        _monthQuery(targetMonth),
        shouldContinue: isCurrent,
        onHolidayStatus: (available) => holidaysAvailable = available,
        onEventsReady: (events) {
          // The grid reads month snapshots too. Mark this snapshot provisional
          // so a later visit still retries the complete event/holiday load.
          if (hadSnapshot ||
              !notify ||
              !isCurrent() ||
              currentMonth.toMonthKey() != monthKey) {
            return;
          }
          final ordered = ModelCalendarEventOrdering.ordered(events);
          _previewMonths.add(monthKey);
          _modelCalendar.cacheMonthEvents(targetMonth, ordered);
          _modelCalendar.setEvents(ordered);
          notifyListeners();
        },
      );

      if (!_isCurrentDataScope(requestGeneration, requestScope) ||
          _reloadTokensByMonth[monthKey] != myToken) {
        return;
      }

      // ✅ STOP UI card 不再觸發 weather
      final ordered = ModelCalendarEventOrdering.ordered(result);
      unawaited(_warmUpWeather(ordered, shouldContinue: isCurrent));
      _modelCalendar.cacheMonthEvents(targetMonth, ordered);
      if (holidaysAvailable) {
        _missingHolidays.remove(monthKey);
      } else {
        _missingHolidays.add(monthKey);
      }
      _previewMonths.remove(monthKey);
      final isCurrentMonth = currentMonth.toMonthKey() == monthKey;
      if (isCurrentMonth) {
        _modelCalendar.setEvents(ordered);
      }
      if (notify && isCurrentMonth && !showProgress) {
        notifyListeners();
      }
    } catch (_) {
      failed = true;
      rethrow;
    } finally {
      if (showProgress &&
          isCurrent() &&
          _monthFeedback?.key == monthKey &&
          _monthFeedback?.token == myToken) {
        _monthFeedback = (
          key: monthKey,
          token: myToken,
          loading: false,
          failed: failed,
        );
        if (currentMonth.toMonthKey() == monthKey) notifyListeners();
      }
    }
  }

  Future<void> _warmUpWeather(
    List<EventItem> events, {
    bool Function()? shouldContinue,
  }) async {
    if (events.isEmpty) return;
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    var reading = true;
    bool isCurrent() =>
        reading &&
        _isCurrentDataScope(generation, scope) &&
        _dataScopeKey == scope &&
        shouldContinue?.call() != false;
    try {
      if (!isCurrent() || !await _networkAvailable() || !isCurrent()) return;
      final context = app_navigator.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      final loc = AppLocalizations.of(context);
      if (loc == null) return;

      final safeList = List<EventItem>.from(events);
      final seenLocations = <String>{};
      final weatherCandidates = <EventViewModel>[];
      const maxPreloadedLocations = 8;
      final window = ModelWeatherForecastWindow(DateTime.now());

      for (final event in safeList) {
        if (!isCurrent()) return;
        final startDate = event.startDate;
        if (startDate == null) continue;
        if (_tableName != TableNames.recommendPlaces &&
            !window.includes(startDate: startDate, endDate: event.endDate)) {
          continue;
        }
        final view = buildViewModel(event: event, loc: loc);
        if (view.locationDisplay.isEmpty ||
            !seenLocations.add(view.locationDisplay)) {
          continue;
        }
        weatherCandidates.add(view);
        if (seenLocations.length >= maxPreloadedLocations) break;
      }
      if (!isCurrent() || weatherCandidates.isEmpty) return;
      final requested = await _serviceWeather.preloadWeatherBatch(
        weatherCandidates,
        tableName: _tableName,
        shouldContinue: isCurrent,
      );
      if (isCurrent() && requested) notifyListeners();
    } catch (error, stackTrace) {
      // Optional enrichment must not fail the month/day load or leak an
      // unhandled error from the unawaited month preload.
      if (isCurrent()) {
        logger.w(
          'Calendar weather preload failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    } finally {
      // In-flight HTTP may finish, but this owner can no longer request more.
      reading = false;
    }
  }

  Future<void> preloadWeatherForDay(List<EventItem> events) async {
    await _warmUpWeather(events);
  }

  EventViewModel buildViewModel({
    required EventItem event,
    required AppLocalizations loc,
  }) {
    EventViewModel tmp = EventViewModel.buildEventViewModel(
      event: event,
      parentLocation: '',
      canDelete: canDelete(account: event.account ?? ''),
      showSubEvents: true,
      loc: loc,
      tableName: _tableName,
    );

    return tmp;
  }

  // ------------------------
  // 月份操作
  // ------------------------
  // 跳轉月並同步資料（若有快取則不重新拉）
  Future<void> goToMonth({required DateTime month}) async {
    if (notifierDisposed) return;
    final target = DateTimeFormatter.monthOnly(month);
    final loads = _monthLoads;
    final requested = _requestedMonth;
    if (loads.isRunning &&
        requested == null &&
        currentMonth.toMonthKey() == target.toMonthKey()) {
      await loads.pending;
      return;
    }
    _requestedMonth = target;
    try {
      await loads.run(() async {
        if (notifierDisposed || !identical(loads, _monthLoads)) return;
        final latest = _requestedMonth;
        _requestedMonth = null;
        if (latest != null) {
          await _goToMonth(latest);
        }
      }, force: true);
    } catch (_) {
      if (notifierDisposed || !identical(loads, _monthLoads)) return;
      if (loads.pending == null) rethrow;
    }
    // Navigation callers (e.g. the month picker) must not animate the page
    // back to an intermediate month while the latest destination is queued.
    while (!notifierDisposed && identical(loads, _monthLoads)) {
      final next = loads.pending;
      if (next == null) break;
      await next;
    }
  }

  Future<void> _goToMonth(DateTime targetMonth) async {
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final key = targetMonth.toMonthKey();
    currentMonth = targetMonth;
    if (_modelCalendar.hasMonthSnapshot(key) &&
        !_previewMonths.contains(key) &&
        !visibleMonthLoad.failed) {
      // ✅ 同步更新 events
      _modelCalendar.setMonthFromCache(key);
      notifyListeners();
    } else {
      try {
        await reloadEvents(month: targetMonth);
      } catch (_) {
        // Keep the visible month selected with its retry state and old rows.
        return;
      }
    }
    if (!_isCurrentDataScope(generation, scope) || _requestedMonth != null) {
      return;
    }
    for (final offset in [1, -1]) {
      unawaited(
        _preloadMonth(
          DateTime(targetMonth.year, targetMonth.month + offset),
          generation,
          scope,
        ),
      );
    }
  }

  Future<void> _preloadMonth(
    DateTime month,
    int generation,
    String scope,
  ) async {
    if (!_isCurrentDataScope(generation, scope)) return;
    try {
      await reloadEvents(month: month, notify: false);
    } catch (error, stackTrace) {
      if (!_isCurrentDataScope(generation, scope)) return;
      // Optional preloading must not fail an already visible current month.
      logger.w(
        'Calendar month preload failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _goToOffsetMonth({required int offset}) async {
    final current = _requestedMonth ?? _modelCalendar.currentMonth;
    await goToMonth(month: DateTime(current.year, current.month + offset));
  }

  // 移動到今天
  Future<void> goToToday() async =>
      await goToMonth(month: DateTimeFormatter.dateOnly(DateTime.now()));

  DateTime pageIndexToMonth({required int index}) {
    final year = _baseDate.year + (index ~/ 12);
    final month = (index % 12) + _baseDate.month;
    return DateTime(year, month);
  }

  // ------------------------
  // 重複事件生成
  // ------------------------
  var _recurrenceRequests = RefreshRequestCoordinator();
  DateTime? _checkedRecurrenceDay;
  final _backgroundDayReads = <(int, DateTime), Future<List<EventItem>>>{};

  Future<List<EventItem>> _readBackgroundDay(DateTime day) {
    final key = (_dataGeneration, day);
    return _backgroundDayReads.putIfAbsent(
      key,
      () => readEventsForConflict(day).whenComplete(() {
        _backgroundDayReads.remove(key);
      }),
    );
  }

  Future<void> checkRecurringEvents({bool force = false}) async {
    if (notifierDisposed) return;
    final isCurrent = captureCalendarMemoryScope();
    await _recurrenceRequests.run(() async {
      if (!isCurrent()) return;
      final today = DateUtils.dateOnly(DateTime.now());
      if (!force && _checkedRecurrenceDay == today) return;
      try {
        if (await _advanceRecurringEvents(today, isCurrent, readFresh: force) &&
            isCurrent()) {
          _checkedRecurrenceDay = today;
        }
      } catch (error, stack) {
        if (isCurrent()) {
          logger.w(
            'Could not check calendar recurrences',
            error: error,
            stackTrace: stack,
          );
        }
      }
    }, force: force);
  }

  Future<bool> _advanceRecurringEvents(
    DateTime today,
    bool Function() calendarScope, {
    required bool readFresh,
  }) async {
    final session = auth;
    final owner = session?.currentAccount;
    if (session == null ||
        owner == null ||
        owner.isEmpty ||
        session.isAnonymous ||
        _tableName != TableNames.calendarEvents) {
      return false;
    }
    final dataRevision = session.personalDataRevision;
    bool isCurrent() =>
        calendarScope() &&
        !session.accountVerificationBlocked &&
        session.personalDataRevision == dataRevision;
    if (!isCurrent()) return false;
    final cached = readFresh
        ? null
        : _modelCalendar.cachedEventsOfDay(
            today,
            acceptsMonth: (month) =>
                !_previewMonths.contains(month.toMonthKey()),
          );
    final candidates =
        (cached ??
                await (readFresh
                    ? readEventsForConflict(today)
                    : _readBackgroundDay(today)))
            .where(
              (event) =>
                  isOwnEvent(event) &&
                  ModelCalendarRecurrence.isDue(event, today),
            )
            .toList();
    if (!isCurrent()) return false;
    if (candidates.isEmpty) return true;
    final repository = RepositoryCalendarRecurrence(
      LocalDataStore.instance,
      supabase,
    );
    final storage = session.preferredStorage;
    var succeeded = true;
    for (final event in candidates) {
      if (!isCurrent()) return false;
      try {
        final next = await repository.advance(
          source: event,
          day: today,
          owner: owner,
          storage: storage,
          isCurrent: isCurrent,
        );
        if (next == null || !isCurrent()) continue;
        final affected = {
          ...ModelCalendar.affectedMonthKeys(
            startDate: event.startDate,
            endDate: event.endDate,
          ),
          ..._modelCalendar.stopRecurrence(event.id),
          ..._modelCalendar.publishCopiedEvent(next),
        };
        final visible = currentMonth.toMonthKey();
        final reloadVisible =
            affected.contains(visible) &&
            (!_modelCalendar.hasMonthSnapshot(visible) ||
                _previewMonths.contains(visible) ||
                visibleMonthLoad.loading);
        _invalidateMonthReads(affected);
        notifyListeners();
        if (reloadVisible) unawaited(retryVisibleMonth());
        await _controllerNotification.scheduleEventReminders(event: next);
      } catch (error, stack) {
        succeeded = false;
        if (isCurrent()) {
          logger.w(
            'Could not advance calendar recurrence',
            error: error,
            stackTrace: stack,
          );
        }
      }
    }
    return succeeded;
  }

  void _checkSavedRecurrence(EventItem event) {
    if (ModelCalendarRecurrence.isDue(event, DateTime.now())) {
      unawaited(checkRecurringEvents(force: true));
    }
  }

  // ------------------------
  // 事件操作
  // ------------------------
  Future<void> addEvent(
    EventItem newEvent, {
    bool stayOnCurrentMonth = true,
  }) async {
    _checkSavedRecurrence(newEvent);
    invalidateEventCache(
      startDate: newEvent.startDate,
      endDate: newEvent.endDate,
    );
    final start = newEvent.startDate;
    if (!stayOnCurrentMonth && start != null) {
      await goToMonth(month: DateTimeFormatter.monthOnly(start));
      return;
    }
    // Re-read the current month without navigating or reusing a snapshot.
    await reloadEvents(
      month: DateTimeFormatter.monthOnly(_modelCalendar.currentMonth),
    );
  }

  Future<void> publishCopiedEvent(EventItem event) async {
    _checkSavedRecurrence(event);
    final affected = _modelCalendar.publishCopiedEvent(event);
    final month = DateTimeFormatter.monthOnly(currentMonth);
    final key = month.toMonthKey();
    _invalidateMonthReads(affected);
    if (!affected.contains(key)) return;
    if (!_modelCalendar.hasMonthSnapshot(key) || _previewMonths.contains(key)) {
      notifyListeners();
      await retryVisibleMonth();
    } else {
      notifyListeners();
    }
  }

  Future<void> onEditEvent({
    required EventItem event,
    required EventItem? updatedEvent,
  }) async {
    if (updatedEvent == null) return;
    _checkSavedRecurrence(updatedEvent);
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    // 移除快取
    invalidateEventCache(startDate: event.startDate, endDate: event.endDate);
    invalidateEventCache(
      startDate: updatedEvent.startDate,
      endDate: updatedEvent.endDate,
    );
    final newMonth = DateTimeFormatter.monthOnly(updatedEvent.startDate!);
    final oldMonth = DateTimeFormatter.monthOnly(event.startDate!);
    final now = DateTimeFormatter.monthOnly(currentMonth);
    await reloadEvents(month: now, notify: true);
    if (newMonth != oldMonth) {
      for (final month in {newMonth, oldMonth}..remove(now)) {
        unawaited(_preloadMonth(month, generation, scope));
      }
    }
  }

  // ✅ 刪除事件，並更新列表與通知 UI
  Future<EventDeletionResult> deleteEvent(EventItem event) async {
    if (notifierDisposed) return const EventDeletionResult();
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final account = auth?.currentAccount ?? '';
    // Do not cancel a valid reminder when the database rejects the deletion.
    await _serviceEvent.deleteEvent(
      currentAccount: account,
      event: event,
      tableName: _tableName,
    );
    if (_isCurrentDataScope(generation, scope)) {
      _invalidateMonthReads(
        event.startDate == null && event.endDate == null
            ? _reloadTokensByMonth.keys.toList()
            : ModelCalendar.affectedMonthKeys(
                startDate: event.startDate,
                endDate: event.endDate,
              ),
      );
      _modelCalendar.removeEvent(event);
      notifyListeners();
    }
    // Reminder cleanup is still needed after the view has switched accounts.
    return ControllerNotification.afterReminderCancellation(
      () async => (await _controllerNotification.cancelAllEventReminders(
        eventId: event.id,
      )).success,
    );
  }

  Future<bool> saveEventWithNotification({
    EventItem? oldEvent,
    required EventItem newEvent,
    bool isNew = true,
    bool preserveMonthSnapshots = false,
  }) async {
    await _serviceEvent.saveEvent(
      currentAccount: auth!.currentAccount ?? '',
      event: newEvent,
      isNew: isNew,
      tableName: _tableName,
    );
    if (!isNew && oldEvent != null) {
      invalidateEventCache(
        startDate: oldEvent.startDate,
        endDate: oldEvent.endDate,
      );
    }
    if (!isNew || !preserveMonthSnapshots) {
      invalidateEventCache(
        startDate: newEvent.startDate,
        endDate: newEvent.endDate,
      );
    }
    if (isNew) {
      return _controllerNotification.syncEventReminder(event: newEvent);
    }
    return oldEvent != null &&
        await _refreshNotification(oldEvent: oldEvent, newEvent: newEvent);
  }

  Future<CalendarReminderSaveResult> saveReminderSettings({
    required EventItem event,
    required CalendarReminderSettings settings,
  }) async {
    const failed = CalendarReminderSaveResult(settingsSaved: false);
    final session = auth;
    final account = session?.currentAccount;
    if (session == null ||
        account == null ||
        account.isEmpty ||
        session.isAnonymous ||
        !isOwnEvent(event) ||
        event.isHoliday ||
        _tableName != TableNames.calendarEvents ||
        notifierDisposed) {
      return failed;
    }
    final isCurrent = captureCalendarMemoryScope();
    final updatedEvent = event.copyWith(
      newReminderOptions: settings.reminders,
      newRepeatOptions: settings.repeat,
    );

    try {
      await _serviceEvent.setCalendarReminders(
        account: account,
        id: event.id,
        settings: settings,
        storage: session.preferredStorage,
        isCurrent: isCurrent,
      );
    } catch (error, stackTrace) {
      logger.e(
        'Save reminder settings failed',
        error: error,
        stackTrace: stackTrace,
      );
      return failed;
    }
    var deviceUpdated = false;
    if (isCurrent()) {
      _invalidateMonthReads(
        ModelCalendar.affectedMonthKeys(
          startDate: event.startDate,
          endDate: event.endDate,
        ),
      );
      _modelCalendar.updateReminderSettings(event.id, settings);
      notifyListeners();
      if (isCurrent()) {
        try {
          deviceUpdated = await _refreshNotification(
            oldEvent: event,
            newEvent: updatedEvent,
          );
        } catch (error, stackTrace) {
          logger.w(
            'Device reminder update failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    }
    final start = updatedEvent.startDate;
    if (isCurrent() &&
        settings.repeat != CalendarRepeatRule.once &&
        start != null &&
        DateTimeCompare.isSameDay(DateTime.now(), start)) {
      try {
        unawaited(checkRecurringEvents(force: true));
      } catch (error, stackTrace) {
        logger.w(
          'Check recurring reminders failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return CalendarReminderSaveResult(
      settingsSaved: true,
      deviceUpdated: deviceUpdated,
    );
  }

  // ✅ 建立單筆事件控制器
  ControllerPageCalendarAdd createAddController({
    EventItem? existingEvent,
    EventItem? templateEvent,
    DateTime? initialDate,
  }) {
    return ControllerPageCalendarAdd(
      auth: auth!,
      tableName: _tableName,
      existingEvent: existingEvent,
      templateEvent: templateEvent,
      initialDate: initialDate,
    );
  }

  List<EventItem> getEventsOfDay(DateTime date) {
    return _modelCalendar.getEventsOfDay(date);
  }

  Future<List<EventItem>> readEventsForConflict(DateTime date) async {
    final session = auth;
    final account = session?.currentAccount;
    if (session == null ||
        account == null ||
        account.isEmpty ||
        session.isAnonymous) {
      throw StateError('Calendar account unavailable');
    }
    final isCurrent = captureCalendarMemoryScope();
    final day = DateUtils.dateOnly(date);
    final rows = await _serviceEvent
        .getEvents(
          tableName: _tableName,
          dateS: day,
          dateE: day,
          inputUser: account,
          storageLocation: session.preferredStorage,
          shouldContinue: isCurrent,
        )
        .timeout(const Duration(seconds: 15));
    if (!isCurrent() || rows == null) {
      throw StateError('Calendar day unavailable');
    }
    return rows;
  }

  /// Reflects a confirmed home write without writing or scheduling again.
  void publishCompletedEvent(String id, {DateTime? start, DateTime? end}) {
    if (notifierDisposed || _tableName != TableNames.calendarEvents) return;
    final affected = {
      ...ModelCalendar.affectedMonthKeys(startDate: start, endDate: end),
      ..._modelCalendar.updateCompletion(id, ownsEvent: isOwnEvent),
    };
    final visible = currentMonth.toMonthKey();
    final replaceRead =
        affected.contains(visible) &&
        (!_modelCalendar.hasMonthSnapshot(visible) ||
            _previewMonths.contains(visible));
    _invalidateMonthReads(affected);
    notifyListeners();
    if (replaceRead) unawaited(retryVisibleMonth());
  }

  final _dayRequests = ControllerCalendarDayRequest();

  bool Function() beginDayOpen() {
    final isCurrent = captureCalendarMemoryScope();
    final visible = currentMonth.toMonthKey();
    return _dayRequests.begin(
      () => isCurrent() && currentMonth.toMonthKey() == visible,
    );
  }

  // ---------------------------------------------------------------------------
  // 🔔 通知管理
  // ---------------------------------------------------------------------------
  Future<bool> _refreshNotification({
    required EventItem oldEvent,
    required EventItem newEvent,
  }) => _tableName != TableNames.calendarEvents
      ? Future.value(false)
      : _controllerNotification.syncEventReminder(
          event: newEvent,
          previousEventId: oldEvent.id,
        );

  Future<void> syncCompletedEventReminders() async {
    if (kIsWeb || _tableName != TableNames.calendarEvents) return;
    final session = auth;
    final account = session?.currentAccount?.trim();
    if (session == null ||
        account == null ||
        account.isEmpty ||
        session.isAnonymous) {
      return;
    }

    final generation = _dataGeneration;
    final storage = session.preferredStorage;
    final accountRevision = session.accountScopeRevision;
    final scope = (
      generation,
      normalizeText(account),
      storage,
      session,
      accountRevision,
    );
    final active = _completedReminderSync;
    if (active != null && active.scope == scope) return active.request;
    bool isCurrent() =>
        !notifierDisposed &&
        !session.notifierDisposed &&
        identical(auth, session) &&
        generation == _dataGeneration &&
        session.accountScopeRevision == accountRevision &&
        !session.accountVerificationBlocked &&
        normalizeText(auth?.currentAccount) == scope.$2 &&
        auth?.preferredStorage == storage;

    final sync = Future<void>.sync(() async {
      try {
        final pending = await _controllerNotification.pendingReminderEventIds();
        if (!isCurrent() || pending?.isEmpty == true) return;
        if (storage == DataStorageLocation.local && pending == null) return;
        final completedIds = storage == DataStorageLocation.local
            ? await RepositoryLocalCalendarReminders(
                session.offline.profiles.store,
              ).completedIds(owner: account, pending: pending!)
            : await _serviceEvent.getCompletedCalendarEventIds(
                account: account,
                pendingEventIds: pending,
              );
        for (final eventId in completedIds.toSet()) {
          if (!isCurrent()) return;
          await _controllerNotification.cancelAllEventReminders(
            eventId: eventId,
          );
        }
      } catch (error, stackTrace) {
        logger.e(
          'Sync completed calendar reminders failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
    _completedReminderSync = (scope: scope, request: sync);
    unawaited(
      sync.whenComplete(() {
        if (identical(_completedReminderSync?.request, sync)) {
          _completedReminderSync = null;
        }
      }),
    );
    return sync;
  }

  Future<void> _showTodayNotifications(bool Function() isViewCurrent) async {
    final session = auth;
    final account = session?.currentAccount;
    if (_tableName != TableNames.calendarEvents ||
        session == null ||
        account == null ||
        account.isEmpty ||
        session.isAnonymous) {
      return;
    }
    final generation = _dataGeneration;
    final accountRevision = session.accountScopeRevision;
    final dataRevision = session.personalDataRevision;
    final reminderRevision = webReminderRevision;
    bool current() =>
        isViewCurrent() &&
        identical(auth, session) &&
        !session.notifierDisposed &&
        !session.accountVerificationBlocked &&
        accountRevision == session.accountScopeRevision &&
        dataRevision == session.personalDataRevision &&
        generation == _dataGeneration &&
        reminderRevision == webReminderRevision;
    if (!current()) return;
    try {
      final today = DateUtils.dateOnly(DateTime.now());
      final events =
          _modelCalendar.cachedEventsOfDay(
            today,
            acceptsMonth: (month) =>
                !_previewMonths.contains(month.toMonthKey()),
          ) ??
          await _readBackgroundDay(today);
      if (!current() || !DateUtils.isSameDay(today, DateTime.now())) return;
      await _controllerNotification.presentTodayEvents(
        account: account,
        events: events,
        closeText: closeText,
        isCurrent: current,
      );
    } catch (error, stackTrace) {
      if (current()) {
        logger.w(
          'Could not read today’s calendar reminders',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  @override
  void dispose() {
    _localeProvider.removeListener(_handleLocaleChange);
    super.dispose();
  }

  // ------------------------
  // 日曆查詢
  // ------------------------
  List<List<DateTime>> getWeeks({required DateTime month}) {
    return _modelCalendar.getWeeks(month);
  }

  List<EventWithRow> getEventRowsForWeek({
    required DateTime month,
    required int weekIndex,
  }) => _modelCalendar.eventRowsForWeek(month, weekIndex);

  // ------------------------
  // 搜尋 / 篩選 / 選擇
  // ------------------------

  // ------------------------
  // 跨 Table 操作
  // ------------------------
  Future<Set<String>> calendarMemoryIds(Set<String> ids) async {
    final current = auth;
    final account = current?.currentAccount;
    if (account == null || current == null || current.isAnonymous) return {};
    final isCurrent = captureCalendarMemoryScope();
    final found = await _serviceEvent.calendarMemoryIds(
      account: account,
      ids: ids,
      storage: current.preferredStorage,
    );
    if (!isCurrent()) {
      throw StateError('Calendar account changed');
    }
    return found;
  }

  bool Function() captureCalendarMemoryScope() {
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    return () => _isCurrentDataScope(generation, scope);
  }

  Future<EventItem?> saveCalendarMemory(
    bool isAlreadyAdded,
    EventItem event,
    DateTime selectedDate,
  ) async {
    return _serviceEventTransfer.toggleEventTransfer(
      isChecked: true,
      isAlreadyAdded: isAlreadyAdded,
      event: event,
      fromTableName: _tableName,
      toTableName: _toTableName,
      selectedDate: selectedDate,
    );
  }

  Future<List<EventItem>?> readDayForOpen(DateTime date) async {
    final isCurrent = captureCalendarMemoryScope();
    final visibleMonth = currentMonth.toMonthKey();
    bool active() => isCurrent() && currentMonth.toMonthKey() == visibleMonth;
    List<EventItem>? known() => _modelCalendar.cachedEventsOfDay(
      date,
      acceptsMonth: (month) => !_previewMonths.contains(month.toMonthKey()),
    );
    if (!active()) return null;
    final cached = known();
    if (cached != null) return cached;
    final target = DateTimeFormatter.monthOnly(date);
    await reloadEvents(
      month: target,
      notify: target.toMonthKey() == visibleMonth,
    );
    if (!active()) return null;
    return known() ?? (throw StateError('Calendar day not loaded'));
  }

  // ------------------------
  // 工具
  // ------------------------
  void clearAll({bool notify = true}) {
    _previewMonths.clear();
    _missingHolidays.clear();
    _holidayRetries.clear();
    _monthFeedback = null;
    _dataGeneration++;
    _monthLoads = RefreshRequestCoordinator();
    _recurrenceRequests = RefreshRequestCoordinator();
    _checkedRecurrenceDay = null;
    _requestedMonth = null;
    _reloadTokensByMonth.clear();
    _modelCalendar.clearAll();
    if (notify && !notifierDisposed) notifyListeners();
  }

  bool isOwnEvent(EventItem event) =>
      auth?.currentAccount?.toLowerCase() == event.account?.toLowerCase();

  Color eventOwnerColor(EventItem event) {
    if (isOwnEvent(event)) return Colors.lightBlue;
    const sharedColors = [
      Color(0xFF7E57C2),
      Color(0xFF00897B),
      Color(0xFFEF6C00),
      Color(0xFF5C6BC0),
      Color(0xFFC2185B),
      Color(0xFF558B2F),
    ];
    final account = event.account?.toLowerCase() ?? '';
    final index =
        account.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        sharedColors.length;
    return sharedColors[index];
  }

  bool canDelete({required String account}) {
    if (auth == null) {
      return false;
    }
    if (_tableName == TableNames.calendarEvents) {
      return auth!.currentAccount?.toLowerCase() == account.toLowerCase();
    }
    return auth!.currentAccount == account ||
        (auth!.isSysAdmin && _tableName != TableNames.memoryTrace);
  }

  // 移動到上一個月份
  Future<void> previousMonth() => _goToOffsetMonth(offset: -1);

  // 移動到下一個月份
  Future<void> nextMonth() => _goToOffsetMonth(offset: 1);

  // ------------------ controller event card ------------------

  // ------------------ Public ------------------
  List<EventWeather>? getForecast({required String locationDisplay}) {
    return _serviceWeather.getForecast(locationDisplay: locationDisplay);
  }

  // 開啟活動連結
  Future<void> onOpenLink(EventViewModel event) async {
    if (notifierDisposed) return;
    await _tracking.openEventLink(
      eventId: event.id,
      eventName: event.name,
      url: event.masterUrl,
    );
  }

  Future<void> onOpenMap(EventViewModel event) async {
    if (notifierDisposed) return;
    await _tracking.openEventMap(
      eventId: event.id,
      eventName: event.name,
      city: event.event.city,
      location: event.event.location,
    );
  }
}
