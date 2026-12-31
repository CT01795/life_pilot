import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_card.dart';
import 'package:life_pilot/calendar/widgets_calendar_events_dialog.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:sembast/sembast_memory.dart';

class _Auth extends ControllerAuth {
  _Auth({super.localStore});
  String account = 'one@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  @override
  String get currentAccount => account;
  @override
  DataStorageLocation get preferredStorage => storage;
  @override
  bool get isSysAdmin => false;
  @override
  bool get accountVerificationBlocked => false;
}

class _Service extends ServiceEvent {
  @override
  Future<Set<String>> calendarMemoryIds({
    required String account,
    required Set<String> ids,
    DataStorageLocation? storage,
  }) async => {};

  final dayReads = <(DateTime?, DateTime?)>[];
  final dayRows = Completer<List<EventItem>?>();
  final deleted = Completer<void>();
  final saved = Completer<void>();
  int calls = 0;
  String? owner;
  final reminderReads = <String, Completer<List<String>>>{};
  final reminderCandidates = <String, Set<String>?>{};
  CalendarReminderSettings? reminderWrite;

  @override
  Future<void> setCalendarReminders({
    required String account,
    required String id,
    required CalendarReminderSettings settings,
    required DataStorageLocation storage,
    required bool Function() isCurrent,
  }) async {
    expect(isCurrent(), isTrue);
    reminderWrite = settings;
  }

  @override
  Future<List<EventItem>?> getEvents({
    required String tableName,
    DateTime? dateS,
    DateTime? dateE,
    String? id,
    String? inputUser,
    DataStorageLocation? storageLocation,
    int? limit,
    int offset = 0,
    bool Function()? shouldContinue,
  }) {
    dayReads.add((dateS, dateE));
    return dayRows.future;
  }

  @override
  Future<List<String>> getCompletedCalendarEventIds({
    required String account,
    Set<String>? pendingEventIds,
  }) {
    reminderCandidates[account] = pendingEventIds;
    return reminderReads
        .putIfAbsent(account, Completer<List<String>>.new)
        .future;
  }

  @override
  Future<void> saveEvent({
    required String currentAccount,
    required EventItem event,
    required bool isNew,
    required String tableName,
    String? originalAccount,
    bool? originalIsApproved,
  }) => saved.future;

  @override
  Future<void> deleteEvent({
    required String currentAccount,
    required EventItem event,
    required String tableName,
  }) {
    calls++;
    owner = currentAccount;
    return deleted.future;
  }
}

class _Modules extends ServiceModule {
  bool pointsAllowed = false;

  @override
  Future<List<String>> loadModulesFromServer(
    String account, {
    bool force = false,
  }) async => [if (pointsAllowed) 'pointsRecord'];
}

class _TodayRemindersPlatform implements ServiceNotificationPlatform {
  final shown = <String>[];

  @override
  Future<List<EventNotification>> getTodayEventNotifications({
    required List<EventItem> events,
    required String close,
  }) async {
    shown.addAll(events.map((event) => event.id));
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications extends ControllerNotification {
  _Notifications() : this._(_TodayRemindersPlatform());
  _Notifications._(this.platform) : super(service: platform);
  final _TodayRemindersPlatform platform;
  final cancelled = <String>[];
  Completer<void>? pending;
  Set<String>? reminderIds;
  bool failDeviceUpdate = false;
  Completer<bool>? reminderUpdate;
  bool deviceUpdated = true;
  bool cancelSucceeds = true;
  @override
  Future<bool> syncEventReminder({
    required EventItem event,
    String? previousEventId,
    bool initializeFirst = false,
    bool cancelOnly = false,
  }) async {
    if (failDeviceUpdate) throw StateError('Scheduling failed');
    return await reminderUpdate?.future ?? deviceUpdated;
  }

  @override
  Future<Set<String>?> pendingReminderEventIds() async => reminderIds;
  @override
  Future<NotificationResult> cancelAllEventReminders({
    required String eventId,
  }) async {
    cancelled.add(eventId);
    await pending?.future;
    return NotificationResult(success: cancelSucceeds);
  }
}

class _MonthLoader extends ServiceCalendarMonth {
  final pending = Completer<List<EventItem>>();
  int calls = 0;

  @override
  Future<List<EventItem>> loadMonth(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
    void Function(List<EventItem>)? onEventsReady,
    void Function(bool available)? onHolidayStatus,
  }) {
    calls++;
    return pending.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Auth auth;
  late _Service service;
  late _Notifications notifications;
  late ModelCalendar model;
  late ControllerCalendar controller;
  late ProviderLocale locale;
  late EventItem event;
  late _MonthLoader loader;
  late Database db;
  late LocalDataStore store;
  var databaseSequence = 0;
  setUp(() async {
    db = await databaseFactoryMemory.openDatabase(
      'calendar-reminder-test-${databaseSequence++}',
    );
    store = LocalDataStore.withDatabase(db);
    auth = _Auth(localStore: store);
    service = _Service();
    notifications = _Notifications();
    model = ModelCalendar();
    locale = ProviderLocale(locale: const Locale('en'));
    event = EventItem(
      id: 'event',
      name: 'old',
      account: 'one@example.com',
      startDate: DateTime(2026, 10, 9),
    );
    loader = _MonthLoader();
    model.currentMonth = DateTime(2026, 10);
    model.cacheMonthEvents(model.currentMonth, [event]);
    controller = ControllerCalendar(
      modelCalendar: model,
      monthLoader: loader,
      serviceEvent: service,
      auth: auth,
      controllerNotification: notifications,
      serviceWeather: ServiceWeather(),
      localeProvider: locale,
      tableName: TableNames.calendarEvents,
      toTableName: TableNames.memoryTrace,
      closeText: 'Close',
    );
  });
  tearDown(() async {
    if (!controller.notifierDisposed) controller.dispose();
    locale.dispose();
    auth.dispose();
    await db.close();
  });

  for (final hasTodayCache in [false, true]) {
    test(
      'calendar open reads only missing today data (cached=$hasTodayCache)',
      () async {
        auth.storage = DataStorageLocation.local;
        controller.updateAuth(auth);
        notifications.reminderIds = {};
        final now = DateTime.now();
        final today = DateUtils.dateOnly(now);
        final selected = DateTime(today.year, today.month - 3);
        model.currentMonth = selected;
        final elapsed = now.subtract(const Duration(minutes: 5));
        final upcoming = EventItem(
          id: 'today-reminder',
          name: 'Reminder',
          account: auth.account,
          startDate: DateUtils.dateOnly(elapsed),
          startTime: TimeOfDay.fromDateTime(elapsed),
          endDate: DateTime(today.year, today.month, today.day + 1),
          endTime: const TimeOfDay(hour: 10, minute: 0),
        );
        if (hasTodayCache) model.cacheMonthEvents(today, [upcoming]);
        final open = controller.init();
        loader.pending.complete([]);
        await Future<void>.delayed(Duration.zero);
        service.dayRows.complete([upcoming]);
        await open;
        expect(controller.currentMonth, selected);
        expect(service.dayReads, hasTodayCache ? isEmpty : [(today, today)]);
        expect(notifications.platform.shown, ['today-reminder']);
      },
    );
  }

  test(
    'signed-in device reminders read pending IDs outside the month cache',
    () async {
      auth.storage = DataStorageLocation.local;
      controller.updateAuth(auth);
      for (final (id, owner, completed) in [
        ('outside-month', auth.account, true),
        ('incomplete', auth.account, false),
        ('not-pending', auth.account, true),
        ('other-owner', 'other@example.com', true),
      ]) {
        await store.put(
          owner: owner,
          resource: TableNames.calendarEvents,
          id: id,
          data: {'id': id, 'account': owner, 'is_completed': completed},
        );
      }
      notifications.reminderIds = {
        'outside-month',
        'incomplete',
        'other-owner',
      };
      await Future.wait([
        controller.syncCompletedEventReminders(),
        controller.syncCompletedEventReminders(),
      ]);
      expect(notifications.cancelled, ['outside-month']);
      expect(loader.calls, 0);
      expect(service.reminderCandidates, isEmpty);
    },
  );

  testWidgets('calendar points require a live grant and event ownership', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final grants = _Modules();
    final modules = ControllerPageMain(
      auth: auth,
      loc: loc,
      initialLocale: const Locale('en'),
      serviceModule: grants,
    );
    addTearDown(modules.dispose);
    final date = event.startDate!;
    final month = DateTime(date.year, date.month);
    model.currentMonth = month;
    model.cacheMonthEvents(month, [
      event,
      EventItem(
        id: 'shared',
        name: 'Shared',
        account: 'other@example.com',
        startDate: date,
      ),
    ]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ControllerPageMain>.value(value: modules),
          ChangeNotifierProvider<ControllerCalendar>.value(value: controller),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CalendarEventsDialog(
              controllerCalendar: controller,
              date: date,
            ),
          ),
        ),
      ),
    );
    CalendarDayCard card(String id, String? owner) =>
        tester.widget<CalendarDayCard>(find.byKey(ValueKey((owner, id))));
    expect(card(event.id, event.account).onPoints, isNull);
    grants.pointsAllowed = true;
    await modules.refreshModules();
    await tester.pump(const Duration(milliseconds: 100));
    final oldCallback = card(event.id, event.account).onPoints!;
    expect(card('shared', 'other@example.com').onPoints, isNull);
    grants.pointsAllowed = false;
    await modules.refreshModules();
    oldCallback(); // No point provider: reaching navigation would throw.
    await tester.pump(const Duration(milliseconds: 100));
    expect(card(event.id, event.account).onPoints, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting the final online row leaves the day and add action', (
    tester,
  ) async {
    final date = event.startDate!;
    model.cacheMonthEvents(DateTime(date.year, date.month), [event]);
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CalendarEventsDialog(
              controllerCalendar: controller,
              date: date,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip(loc.delete));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, loc.delete));
    await tester.pumpAndSettle();
    expect(service.calls, 1);
    await tester.runAsync(() async {
      service.deleted.complete();
      await service.deleted.future;
    });
    await tester.pumpAndSettle();
    expect(model.getEventsOfDay(date), isEmpty);
    expect(find.byKey(ValueKey((event.account, event.id))), findsNothing);
    expect(find.text(loc.calendarDayEmpty), findsOneWidget);
    expect(find.byTooltip(loc.add), findsOneWidget);
  });

  testWidgets('holiday retry stays in place while the month remains visible', (
    tester,
  ) async {
    var retries = 0;
    Future<void> mount(bool busy, {bool loadingMonth = false}) =>
        tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: CalendarViewport(
                weekdayHeader: const SizedBox.shrink(),
                monthView: const Text('Current month'),
                holidaysUnavailable: true,
                retryingHolidays: busy,
                loading: loadingMonth,
                onRetryHolidays: () => retries++,
              ),
            ),
          ),
        );
    final retry = find.widgetWithText(TextButton, 'Retry');
    await mount(false);
    final before = tester.getCenter(retry);
    await tester.tap(retry);
    expect(retries, 1);
    await mount(true);
    expect(tester.getCenter(retry), before);
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Current month'), findsOneWidget);
    await mount(false, loadingMonth: true);
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  test(
    'saving empty reminders patches cached days without rereading a month',
    () async {
      notifications.failDeviceUpdate = true;
      model.currentMonth = DateTime(2026, 10);
      model.cacheMonthEvents(model.currentMonth, [event]);
      model.updateCompletion(event.id);
      const settings = (
        repeat: CalendarRepeatRule.once,
        reminders: <CalendarReminderOption>[],
      );
      final result = await controller.saveReminderSettings(
        event: event,
        settings: settings,
      );
      expect(result.settingsSaved, isTrue);
      expect(result.deviceUpdated, isFalse);
      expect(service.reminderWrite, settings);
      expect(calendarReminderFields(settings)[EventFields.reminderOptions], []);
      final day = controller.getEventsOfDay(event.startDate!);
      expect(day.single.reminderOptions, isEmpty);
      expect(day.single.isCompleted, isTrue);
      expect(loader.calls, 0);
    },
  );

  test(
    'changed account starts a new reminder read and ignores old IDs',
    () async {
      notifications.reminderIds = {'old', 'new'};
      final old = controller.syncCompletedEventReminders();
      await Future<void>.delayed(Duration.zero);
      auth.account = 'two@example.com';
      controller.updateAuth(auth);
      final next = controller.syncCompletedEventReminders();
      await Future<void>.delayed(Duration.zero);
      expect(service.reminderCandidates['two@example.com'], {'old', 'new'});
      service.reminderReads['two@example.com']!.complete(['new']);
      await next;
      service.reminderReads['one@example.com']!.complete(['old']);
      await old;
      expect(notifications.cancelled, ['new']);
    },
  );

  test('no pending reminders skips the cloud read', () async {
    notifications.reminderIds = {};
    await controller.syncCompletedEventReminders();
    expect(service.reminderReads, isEmpty);
  });

  test('conflict check reads a day outside the loaded month', () async {
    final target = DateTime(2027, 3, 9);
    final read = controller.readEventsForConflict(DateTime(2027, 3, 9, 15));
    expect(service.dayReads, [(target, target)]);
    final conflict = EventItem(id: 'conflict', startDate: target);
    service.dayRows.complete([conflict]);
    expect(await read, [conflict]);
  });

  test('confirmed home completion updates cache without writing again', () {
    model.cacheMonthEvents(DateTime(2026, 10), [event]);
    controller.publishCompletedEvent(event.id, start: event.startDate);
    expect(model.getEventsOfDay(event.startDate!).single.isCompleted, isTrue);
    expect(service.dayReads, isEmpty);
    expect(notifications.cancelled, isEmpty);
  });

  for (final offline in [false, true]) {
    testWidgets('day completion is a read-only label (offline=$offline)', (
      tester,
    ) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      Widget screen(EventItem event) => ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CalendarDayCard(event: event, offline: offline),
          ),
        ),
      );
      await tester.pumpWidget(screen(event));
      expect(find.text(loc.eventCompleted), findsNothing);
      await tester.pumpWidget(screen(event.copyWith(newIsCompleted: true)));
      expect(find.text(loc.eventCompleted), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  test('the newest day open wins within the same calendar month', () {
    final first = controller.beginDayOpen();
    final last = controller.beginDayOpen();
    expect(first(), isFalse);
    expect(last(), isTrue);
    auth.account = 'other@example.com';
    expect(last(), isFalse);
  });

  for (final crossMonth in [false, true]) {
    test(
      'committed edit patches month and ignores old reads (crossMonth=$crossMonth)',
      () async {
        final month = DateTime(2026, 10);
        final destination = crossMonth ? DateTime(2026, 12) : month;
        final movedDay = DateTime(destination.year, destination.month, 12);
        final moved = event.copyWith(
          newStartDate: movedDay,
          newEndDate: movedDay,
        );
        final kept = EventItem(id: 'kept', startDate: movedDay);
        model.currentMonth = month;
        model.cacheMonthEvents(month, [event, if (!crossMonth) kept]);
        if (crossMonth) model.cacheMonthEvents(destination, [kept]);
        final oldRead = controller.reloadEvents();
        notifications.reminderUpdate = Completer<bool>();
        final saving = controller.saveEventWithNotification(
          oldEvent: event,
          newEvent: moved,
          isNew: false,
        );
        expect(model.getEventsOfDay(event.startDate!), [event]);
        service.saved.complete();
        await Future<void>.delayed(Duration.zero);
        expect(model.getEventsOfDay(event.startDate!), isEmpty);
        expect(model.getEventsOfDay(movedDay), unorderedEquals([moved, kept]));
        final week = model
            .getWeeks(destination)
            .indexWhere((week) => week.contains(movedDay));
        expect(
          model.eventRowsForWeek(destination, week).map((row) => row.event.id),
          unorderedEquals([event.id, kept.id]),
        );
        loader.pending.complete([event, if (!crossMonth) kept]);
        await oldRead;
        expect(controller.currentMonth, month);
        expect(model.getEventsOfDay(event.startDate!), isEmpty);
        expect(model.getEventsOfDay(movedDay), unorderedEquals([moved, kept]));
        expect(loader.calls, 1);
        notifications.reminderUpdate!.complete(false);
        expect(await saving, isFalse);
      },
    );
  }

  test('shared readonly event never reaches the delete service', () async {
    await expectLater(
      controller.deleteEvent(event.copyWith(newAccount: 'other@example.com')),
      throwsStateError,
    );
    expect(service.calls, 0);
    expect(notifications.cancelled, isEmpty);
  });

  test('only confirmed deletion cancels reminder and updates model', () async {
    final pending = controller.deleteEvent(event);
    expect(service.owner, 'one@example.com');
    expect(notifications.cancelled, isEmpty);
    expect(model.monthSnapshot(model.currentMonth), [event]);
    service.deleted.complete();
    await pending;
    expect(notifications.cancelled, ['event']);
    expect(model.monthSnapshot(DateTime(2026, 10)), isEmpty);
  });

  test('failed deletion preserves reminders and visible data', () async {
    final pending = controller.deleteEvent(event);
    final result = expectLater(pending, throwsStateError);
    service.deleted.completeError(StateError('denied'));
    await result;
    expect(notifications.cancelled, isEmpty);
    expect(model.monthSnapshot(model.currentMonth), [event]);
  });

  test('a reminder retry does not send a second calendar deletion', () async {
    notifications.cancelSucceeds = false;
    final pending = controller.deleteEvent(event);
    service.deleted.complete();
    final result = await pending;
    expect(model.monthSnapshot(DateTime(2026, 10)), isEmpty);
    expect(result.retryReminder, isNotNull);
    notifications.cancelSucceeds = true;
    expect(await result.retryReminder!(), isTrue);
    expect(notifications.cancelled, ['event', 'event']);
    expect(service.calls, 1);
  });

  test(
    'late month read cannot restore a deleted row or discard its peers',
    () async {
      final month = DateTime(2026, 10);
      final day = event.startDate!;
      final kept = EventItem(id: 'kept', name: 'kept', startDate: day);
      model.currentMonth = month;
      model.cacheMonthEvents(month, [event, kept]);
      final week = model
          .getWeeks(month)
          .indexWhere((week) => week.contains(day));
      Iterable<String> gridIds() =>
          model.eventRowsForWeek(month, week).map((row) => row.event.id);
      expect(gridIds(), unorderedEquals([event.id, kept.id]));
      final old = controller.reloadEvents();
      final deletion = controller.deleteEvent(event);
      service.deleted.complete();
      await deletion;
      expect(gridIds(), [kept.id]);
      expect(model.getEventsOfDay(day), [kept]);
      loader.pending.complete([event, kept]);
      await old;
      expect(model.monthSnapshot(model.currentMonth), [kept]);
      expect(gridIds(), [kept.id]);
      expect(model.getEventsOfDay(day), [kept]);
    },
  );

  for (final local in [false, true]) {
    test(
      'scope switch local=$local preserves new model but cancels deleted reminder',
      () async {
        final pending = controller.deleteEvent(event);
        if (local) {
          auth.storage = DataStorageLocation.local;
        } else {
          auth.account = 'two@example.com';
        }
        controller.updateAuth(auth);
        final replacement = EventItem(
          id: event.id,
          name: 'new',
          startDate: event.startDate,
        );
        model.cacheMonthEvents(model.currentMonth, [replacement]);
        var updates = 0;
        controller.addListener(() => updates++);
        service.deleted.complete();
        await pending;
        expect(notifications.cancelled, ['event']);
        expect(model.monthSnapshot(model.currentMonth), [replacement]);
        expect(updates, 0);
      },
    );
  }

  test(
    'scope change while cancelling reminder cannot remove new data',
    () async {
      notifications.pending = Completer<void>();
      final pending = controller.deleteEvent(event);
      service.deleted.complete();
      await Future<void>.delayed(Duration.zero);
      expect(notifications.cancelled, ['event']);
      auth.account = 'two@example.com';
      controller.updateAuth(auth);
      final replacement = EventItem(
        id: event.id,
        name: 'new',
        startDate: event.startDate,
      );
      model.cacheMonthEvents(model.currentMonth, [replacement]);
      notifications.pending!.complete();
      await pending;
      expect(model.monthSnapshot(model.currentMonth), [replacement]);
    },
  );

  test(
    'disposal preserves cancellation of successfully deleted event',
    () async {
      final pending = controller.deleteEvent(event);
      controller.dispose();
      service.deleted.complete();
      await pending;
      expect(notifications.cancelled, ['event']);
      expect(model.monthSnapshot(model.currentMonth), [event]);
      await controller.deleteEvent(event);
      expect(service.calls, 1);
    },
  );
}
