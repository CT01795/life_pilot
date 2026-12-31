import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'dart:async';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';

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
import 'package:life_pilot/calendar/service_calendar_sharing.dart';
import 'package:life_pilot/event/event_date_range.dart';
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
import 'package:life_pilot/calendar/controller_calendar_reminder_retry.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:life_pilot/utils/model_weather_forecast_window.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/network_availability.dart';
import 'package:life_pilot/utils/service/service_notification/notification_overlay.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/supabase.dart';

class ControllerCalendar extends SafeChangeNotifier {
  final ServiceCalendarSharing _sharing;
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
  String _closeText;
  Locale? _lastLocale;
  ({Object scope, Future<void> request})? _completedReminderSync;

  // ------------------------
  // 狀態
  // ------------------------
  final Map<String, int> _reloadTokensByMonth = {};
  final _publishedMonthEvents = <String, int>{};
  final _pendingMonthEvents = <String, Completer<Object?>>{};
  final _missingHolidays = <String>{};
  final _holidayRetries = <String, Object>{};
  ({String key, int token, bool loading, bool failed, bool retrying})?
  _monthFeedback;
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

  List<EventItem>? get visibleMonthSnapshot =>
      _modelCalendar.monthSnapshot(currentMonth);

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
  bool get visibleEventsLoading =>
      visibleMonthLoad.loading &&
      !_publishedMonthEvents.containsKey(currentMonth.toMonthKey());
  bool get retryingVisibleEvents =>
      visibleEventsLoading && _monthFeedback?.retrying == true;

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

  Future<void> Function()? get visibleHolidayRetry {
    final month = currentMonth;
    if (notifierDisposed ||
        visibleMonthLoad.loading ||
        !visibleHolidaysUnavailable ||
        retryingVisibleHolidays) {
      return null;
    }
    final revision = _monthNavigationRevision;
    final current = captureCalendarMemoryScope();
    bool sameVisit() =>
        current() &&
        currentMonth == month &&
        revision == _monthNavigationRevision;
    return () async {
      if (!sameVisit() || visibleMonthLoad.loading) return;
      await _loadMissingMonthHolidays(
        month,
        force: true,
        stillVisible: sameVisit,
      );
    };
  }

  Future<void> retryVisibleHolidays() async =>
      await visibleHolidayRetry?.call();

  Future<void> _loadMissingMonthHolidays(
    DateTime month, {
    bool force = false,
    bool Function()? stillVisible,
  }) async {
    final key = month.toMonthKey();
    if (notifierDisposed ||
        !_missingHolidays.contains(key) ||
        !_modelCalendar.hasMonthSnapshot(key) ||
        _holidayRetries.containsKey(key)) {
      return;
    }
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final token = Object();
    _holidayRetries[key] = token;
    notifyListeners();
    try {
      final query = _monthQuery(month);
      final result = await (force
          ? _monthLoader.loadFreshHolidays(query)
          : _monthLoader.loadHolidays(query));
      if (!_isCurrentDataScope(generation, scope) ||
          stillVisible?.call() == false ||
          !identical(_holidayRetries[key], token) ||
          !_modelCalendar.hasMonthSnapshot(key) ||
          !_missingHolidays.contains(key)) {
        return;
      }
      if (result.available) {
        // Merge into the latest month, never the event rows originally read.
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

  Future<void> _refreshVisibleMonth() async {
    if (visibleMonthLoad.loading) return;
    try {
      await reloadEvents(month: currentMonth);
    } catch (_) {
      // The foreground read reports its failure through visibleMonthLoad.
    }
  }

  /// A cleanup invalidates the full snapshot, including its holiday state.
  Future<void> refreshVisibleAfterCleanup() => _refreshVisibleMonth();

  int _monthNavigationRevision = 0;

  Future<void> Function()? get visibleMonthRetry {
    final feedback = _monthFeedback;
    if (feedback == null || !visibleMonthLoad.failed) return null;
    final target = currentMonth;
    final revision = _monthNavigationRevision;
    final isCurrent = captureCalendarMemoryScope();
    return () async {
      if (!isCurrent() ||
          currentMonth != target ||
          revision != _monthNavigationRevision ||
          _monthFeedback != feedback) {
        return;
      }
      try {
        await reloadEvents(month: target, eventsOnly: true, retrying: true);
      } catch (_) {
        // The inline month feedback remains available for another attempt.
      }
    };
  }

  void invalidateEventCache({required DateTime? startDate, DateTime? endDate}) {
    final keys = ModelCalendar.affectedMonthKeys(
      startDate: startDate,
      endDate: endDate,
    );
    _invalidateMonthReads(keys);
    _modelCalendar.invalidateEventRange(startDate: startDate, endDate: endDate);
  }

  void _invalidateMonthReads(
    Iterable<String> keys, {
    bool keepPendingHolidays = false,
  }) {
    for (final key in keys) {
      final token = _reloadTokensByMonth[key];
      if (keepPendingHolidays &&
          token != null &&
          _publishedMonthEvents[key] == token) {
        continue;
      }
      _publishedMonthEvents.remove(key);
      _pendingMonthEvents.remove(key)?.complete();
      if (token != null) _reloadTokensByMonth[key] = token + 1;
      if (_monthFeedback?.key == key) _monthFeedback = null;
    }
  }

  static final DateTime _baseDate = DateTime(1911, 1);
  int get firstMonthYear => _baseDate.year;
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
    required this._closeText,
    EventTrackingService? eventTracking,
    ServiceCalendarMonth? monthLoader,
    ServiceCalendarSharing? sharingService,
    Future<bool> Function()? networkAvailable,
  }) : _tracking = eventTracking ?? EventTrackingService(),
       _sharing = sharingService ?? ServiceCalendarSharing(),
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
    unawaited(_refreshVisibleMonth());
  }

  void updateLocalization(AppLocalizations loc) {
    _closeText = loc.close;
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
  Future<void> reloadEvents({
    bool notify = true,
    DateTime? month,
    bool eventsOnly = false,
    bool retrying = false,
  }) async {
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
    _publishedMonthEvents.remove(monthKey);
    _pendingMonthEvents.remove(monthKey)?.complete();
    final eventsReady = _pendingMonthEvents[monthKey] = Completer<Object?>();
    void signalEvents([Object? error]) {
      if (!identical(_pendingMonthEvents[monthKey], eventsReady)) return;
      _pendingMonthEvents.remove(monthKey);
      eventsReady.complete(error);
    }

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
        retrying: retrying,
      );
      notifyListeners();
    }
    var failed = false;
    var holidaysAvailable = true;
    try {
      if (!isCurrent()) return;
      final result = eventsOnly
          ? await _monthLoader.loadEvents(
              _monthQuery(targetMonth),
              shouldContinue: isCurrent,
            )
          : await _monthLoader.loadMonth(
              _monthQuery(targetMonth),
              shouldContinue: isCurrent,
              onHolidayStatus: (available) => holidaysAvailable = available,
              onEventsReady: (events) {
                if (!isCurrent()) return;
                final ordered = ModelCalendarEventOrdering.ordered([
                  ...events,
                  ...?_modelCalendar
                      .monthSnapshot(targetMonth)
                      ?.where((e) => e.isHoliday),
                ]);
                _publishedMonthEvents[monthKey] = myToken;
                _modelCalendar.cacheMonthEvents(targetMonth, ordered);
                signalEvents();
                if (showProgress && currentMonth.toMonthKey() == monthKey) {
                  notifyListeners();
                }
              },
            );

      if (!_isCurrentDataScope(requestGeneration, requestScope) ||
          _reloadTokensByMonth[monthKey] != myToken) {
        return;
      }

      // ✅ STOP UI card 不再觸發 weather
      final ordered = ModelCalendarEventOrdering.ordered([
        ...result,
        if (eventsOnly)
          ...?_modelCalendar
              .monthSnapshot(targetMonth)
              ?.where((e) => e.isHoliday),
      ]);
      if (_publishedMonthEvents[monthKey] == myToken) {
        // Event rows are already live and may have been edited or deleted.
        final holidays = result.where((e) => e.isHoliday).toList();
        if (holidaysAvailable || holidays.isNotEmpty) {
          _modelCalendar.replaceMonthHolidays(targetMonth, holidays);
        }
      } else {
        _modelCalendar.cacheMonthEvents(targetMonth, ordered);
      }
      signalEvents();
      unawaited(
        _warmUpWeather(
          _modelCalendar.monthSnapshot(targetMonth) ?? const [],
          shouldContinue: isCurrent,
        ),
      );
      if (eventsOnly) {
        if (!hadSnapshot) {
          _missingHolidays.add(monthKey);
        }
      } else if (holidaysAvailable) {
        _missingHolidays.remove(monthKey);
      } else {
        _missingHolidays.add(monthKey);
      }
      final isCurrentMonth = currentMonth.toMonthKey() == monthKey;
      if (notify && isCurrentMonth && !showProgress) {
        notifyListeners();
      }
    } catch (error) {
      failed = true;
      signalEvents(error);
      rethrow;
    } finally {
      signalEvents();
      if (_publishedMonthEvents[monthKey] == myToken && isCurrent()) {
        _publishedMonthEvents.remove(monthKey);
      }
      if (showProgress &&
          isCurrent() &&
          _monthFeedback?.key == monthKey &&
          _monthFeedback?.token == myToken) {
        _monthFeedback = (
          key: monthKey,
          token: myToken,
          loading: false,
          failed: failed,
          retrying: false,
        );
        if (currentMonth.toMonthKey() == monthKey) notifyListeners();
      }
    }
  }

  Future<void> _warmUpWeather(
    List<EventItem> events, {
    bool Function()? shouldContinue,
  }) async {
    if (events.isEmpty || usesDeviceStorage) return;
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    var reading = true;
    bool isCurrent() =>
        reading &&
        !usesDeviceStorage &&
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
      canDelete: canDeleteEvent(event),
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
    if ((requested ?? currentMonth).toMonthKey() != target.toMonthKey()) {
      _monthNavigationRevision++;
      _dayRequests.invalidate();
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
    if (currentMonth.toMonthKey() != key) _dayRequests.invalidate();
    _modelCalendar.currentMonth = targetMonth;
    if (_modelCalendar.hasMonthSnapshot(key) && !visibleMonthLoad.failed) {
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
    final key = month.toMonthKey();
    if (!_isCurrentDataScope(generation, scope) ||
        _modelCalendar.hasMonthSnapshot(key) ||
        !_preloadingMonths.add(key)) {
      return;
    }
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
    } finally {
      if (_isCurrentDataScope(generation, scope)) _preloadingMonths.remove(key);
    }
  }

  final _preloadingMonths = <String>{};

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
    final cached = readFresh ? null : _modelCalendar.cachedEventsOfDay(today);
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
          ..._modelCalendar.stopRecurrence(event.id, owner: event.account),
          ..._modelCalendar.publishCopiedEvent(next),
        };
        final visible = currentMonth.toMonthKey();
        final reloadVisible =
            affected.contains(visible) &&
            (!_modelCalendar.hasMonthSnapshot(visible) || visibleEventsLoading);
        _invalidateMonthReads(affected, keepPendingHolidays: true);
        notifyListeners();
        if (reloadVisible) unawaited(_refreshVisibleMonth());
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

  Future<void> _publishMonthMutation(Set<String> affected) async {
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final visible = currentMonth.toMonthKey();
    _invalidateMonthReads(affected, keepPendingHolidays: true);
    if (!affected.contains(visible)) return;
    final incomplete = !_modelCalendar.hasMonthSnapshot(visible);
    notifyListeners();
    if (incomplete &&
        _isCurrentDataScope(generation, scope) &&
        currentMonth.toMonthKey() == visible) {
      await _refreshVisibleMonth();
    }
  }

  // ✅ 刪除事件，並更新列表與通知 UI
  Future<EventDeletionResult> deleteEvent(EventItem event) async {
    if (notifierDisposed) return const EventDeletionResult();
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    final account = auth?.currentAccount ?? '';
    if (account.isEmpty || !canDeleteEvent(event)) {
      throw StateError('Calendar event cannot be deleted in this scope');
    }
    final current = captureCalendarMemoryScope();
    if (!isOwnEvent(event)) {
      if (!current() || !canEditSharedEvent(event)) {
        throw StateError('Calendar editor access denied');
      }
      await _sharing.mutateEditorEvent(event);
      if (_isCurrentDataScope(generation, scope)) {
        unawaited(
          _publishMonthMutation({
            ..._modelCalendar.removeEvent(event),
            ...ModelCalendar.affectedMonthKeys(
              startDate: event.startDate,
              endDate: event.endDate,
            ),
          }),
        );
      }
      // The editor never touches the owner's device notifications.
      return const EventDeletionResult();
    }
    // Do not cancel a valid reminder when the database rejects the deletion.
    await _serviceEvent.deleteEvent(
      currentAccount: account,
      event: event,
      tableName: _tableName,
    );
    if (_isCurrentDataScope(generation, scope)) {
      final affected = {
        ..._modelCalendar.removeEvent(event),
        if (event.startDate == null && event.endDate == null)
          ..._reloadTokensByMonth.keys
        else
          ...ModelCalendar.affectedMonthKeys(
            startDate: event.startDate,
            endDate: event.endDate,
          ),
      };
      unawaited(_publishMonthMutation(affected));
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
  }) async {
    final result = await saveEventWithFeedback(
      oldEvent: oldEvent,
      newEvent: newEvent,
      isNew: isNew,
    );
    return !(await result.issues ?? const []).any(
      (issue) => issue.kind == EditorSaveIssueKind.reminder,
    );
  }

  Future<EditorSaveResult> saveEventWithFeedback({
    EventItem? oldEvent,
    required EventItem newEvent,
    bool isNew = true,
  }) async {
    final current = captureCalendarMemoryScope();
    if (!current()) throw StateError('Calendar scope changed');
    if (!isNew && oldEvent == null) throw ArgumentError.notNull('oldEvent');
    if (!isNew && !canSaveCalendarDraft(oldEvent)) {
      throw StateError('Calendar editor access denied');
    }
    if (!isNew &&
        oldEvent!.account?.isNotEmpty == true &&
        !isOwnEvent(oldEvent)) {
      normalizeSavedEventDates(newEvent);
      final saved = await _sharing.mutateEditorEvent(
        oldEvent,
        replacement: newEvent,
      );
      if (!current()) return const EditorSaveResult();
      final refresh = _editorMonthIssue(
        _modelCalendar.publishEditedEvent(oldEvent, saved),
      );
      // The editor never touches the owner's device notifications.
      return EditorSaveResult(
        isCurrent: current,
        issues: refresh.then((issue) => [?issue]),
      );
    }
    await _serviceEvent.saveEvent(
      currentAccount: auth!.currentAccount ?? '',
      event: newEvent,
      isNew: isNew,
      tableName: _tableName,
    );
    if (!current()) return const EditorSaveResult();
    final refresh = _editorMonthIssue(
      isNew
          ? _modelCalendar.publishCopiedEvent(newEvent)
          : _modelCalendar.publishEditedEvent(oldEvent!, newEvent),
    );
    final reminder = _editorReminderIssue(
      newEvent,
      oldEvent: isNew ? null : oldEvent,
      current: current,
    );
    return EditorSaveResult(
      isCurrent: current,
      issues: (() async => [?(await refresh), ?(await reminder)])(),
    );
  }

  Future<EditorSaveIssue?> _editorMonthIssue(Set<String> affected) {
    final month = currentMonth;
    final revision = _monthNavigationRevision;
    final accountCurrent = captureCalendarMemoryScope();
    bool current() =>
        accountCurrent() &&
        month == currentMonth &&
        revision == _monthNavigationRevision;
    var first = true;
    return editorSaveReadIssue(
      isCurrent: current,
      read: () async {
        if (first) {
          first = false;
          await _publishMonthMutation(affected);
          return !affected.contains(month.toMonthKey()) ||
              !visibleMonthLoad.failed;
        }
        await visibleMonthRetry?.call();
        return !visibleMonthLoad.failed;
      },
    );
  }

  Future<EditorSaveIssue?> _editorReminderIssue(
    EventItem saved, {
    required EventItem? oldEvent,
    required bool Function() current,
  }) async {
    if (!current()) return null;
    Future<bool> sync(EventItem event) => oldEvent == null
        ? _controllerNotification.syncEventReminder(event: event)
        : _refreshNotification(oldEvent: oldEvent, newEvent: event);
    var updated = false;
    try {
      updated = await sync(saved);
    } catch (error, stackTrace) {
      logger.w(
        'Saved event reminder update failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (current()) _checkSavedRecurrence(saved);
    }
    if (updated || !current()) return null;
    return EditorSaveIssue(
      EditorSaveIssueKind.reminder,
      retry: calendarDeviceReminderRetry(
        saved: saved,
        isCurrent: current,
        readDay: readEventsForConflict,
        sync: sync,
      ),
    );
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
        keepPendingHolidays: true,
      );
      _modelCalendar.updateReminderSettings(
        event.id,
        settings,
        owner: event.account,
      );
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
      retryDeviceUpdate: deviceUpdated || !isCurrent()
          ? null
          : calendarDeviceReminderRetry(
              saved: updatedEvent,
              isCurrent: isCurrent,
              readDay: readEventsForConflict,
              sync: (current) =>
                  _refreshNotification(oldEvent: current, newEvent: current),
            ),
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
        affected.contains(visible) && !_modelCalendar.hasMonthSnapshot(visible);
    _invalidateMonthReads(affected, keepPendingHolidays: true);
    notifyListeners();
    if (replaceRead) unawaited(_refreshVisibleMonth());
  }

  final _dayRequests = ControllerCalendarDayRequest();

  bool Function() beginDayOpen() {
    final isCurrent = captureCalendarMemoryScope();
    final visible = currentMonth.toMonthKey();
    return _dayRequests.begin(
      () =>
          isCurrent() &&
          currentMonth.toMonthKey() == visible &&
          (_requestedMonth?.toMonthKey() ?? visible) == visible,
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
          _modelCalendar.cachedEventsOfDay(today) ??
          await _readBackgroundDay(today);
      if (!current() || !DateUtils.isSameDay(today, DateTime.now())) return;
      await _controllerNotification.presentTodayEvents(
        account: account,
        events: events,
        closeText: _closeText,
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

  String calendarMemoryId(EventItem event) =>
      ServiceEventTransfer.calendarMemoryId(event, auth?.currentAccount ?? '');

  CalendarMemorySource memorySourceForDay(bool Function() isCurrent) {
    final active = captureCalendarMemoryScope();
    return (
      read: calendarMemoryIds,
      idForEvent: calendarMemoryId,
      isCurrent: () => active() && isCurrent() && auth?.isAnonymous == false,
    );
  }

  bool Function() captureCalendarMemoryScope() {
    final generation = _dataGeneration;
    final scope = _currentDataScopeKey(auth);
    return () => _isCurrentDataScope(generation, scope);
  }

  Future<bool> saveCalendarMemory(
    bool isAlreadyAdded,
    EventItem event,
    DateTime selectedDate,
  ) async {
    final saved = await _serviceEventTransfer.toggleEventTransfer(
      isChecked: true,
      isAlreadyAdded: isAlreadyAdded,
      event: event,
      fromTableName: _tableName,
      toTableName: _toTableName,
      selectedDate: selectedDate,
    );
    return saved != null;
  }

  Future<List<EventItem>?> readDayForOpen(DateTime date) async {
    final isCurrent = captureCalendarMemoryScope();
    final visibleMonth = currentMonth.toMonthKey();
    final navigation = _monthNavigationRevision;
    bool active() =>
        isCurrent() &&
        navigation == _monthNavigationRevision &&
        currentMonth.toMonthKey() == visibleMonth;
    List<EventItem>? known() => _modelCalendar.cachedEventsOfDay(date);
    if (!active()) return null;
    final cached = known();
    if (cached != null) return cached;
    final target = DateTimeFormatter.monthOnly(date);
    final weeks = _modelCalendar.getWeeks(currentMonth);
    final day = DateUtils.dateOnly(date);
    final inVisibleWindow =
        !day.isBefore(weeks.first.first) && !day.isAfter(weeks.last.last);
    final targetKey = target.toMonthKey();
    Completer<Object?>? waiting() =>
        (inVisibleWindow ? _pendingMonthEvents[visibleMonth] : null) ??
        _pendingMonthEvents[targetKey];
    if (waiting() != null) {
      while (true) {
        final pending = waiting();
        if (pending == null) break;
        final failure = await pending.future;
        if (!active()) return null;
        final loaded = known();
        if (loaded != null) return loaded;
        if (failure != null) throw failure;
      }
      throw StateError('Calendar day not loaded');
    }
    await reloadEvents(
      month: target,
      notify: target.toMonthKey() == visibleMonth,
      eventsOnly: true,
    );
    if (!active()) return null;
    final events = known() ?? (throw StateError('Calendar day not loaded'));
    unawaited(_loadMissingMonthHolidays(target));
    return events;
  }

  // ------------------------
  // 工具
  // ------------------------
  void clearAll({bool notify = true}) {
    _publishedMonthEvents.clear();
    for (final read in _pendingMonthEvents.values) {
      read.complete();
    }
    _pendingMonthEvents.clear();
    _preloadingMonths.clear();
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

  bool canSaveCalendarDraft(EventItem? original) =>
      original == null ||
      original.account?.isNotEmpty != true ||
      isOwnEvent(original) ||
      canEditSharedEvent(original);

  bool canEditSharedEvent(EventItem event) =>
      !notifierDisposed &&
      _tableName == TableNames.calendarEvents &&
      auth?.currentAccount?.isNotEmpty == true &&
      auth?.isAnonymous == false &&
      auth?.preferredStorage == DataStorageLocation.cloud &&
      !event.isHoliday &&
      !isOwnEvent(event) &&
      event.sharedCalendarEditable;

  bool get usesDeviceStorage =>
      auth?.preferredStorage == DataStorageLocation.local;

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

  bool canDeleteEvent(EventItem event) =>
      !notifierDisposed &&
      !event.isHoliday &&
      auth?.isAnonymous == false &&
      auth?.currentAccount?.isNotEmpty == true &&
      (isOwnEvent(event) || canEditSharedEvent(event));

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
  Future<bool> onOpenLink(EventViewModel event) async {
    if (notifierDisposed || usesDeviceStorage) return false;
    return _tracking.openEventLink(
      eventId: event.id,
      eventName: event.name,
      url: event.masterUrl,
    );
  }

  Future<bool> onOpenMap(EventViewModel event) async {
    if (notifierDisposed || usesDeviceStorage) return false;
    return _tracking.openEventMap(
      eventId: event.id,
      eventName: event.name,
      city: event.event.city,
      location: event.event.location,
    );
  }
}
