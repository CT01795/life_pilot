import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/auth/widgets_account_verification_gate.dart';
import 'package:life_pilot/auth/widgets_offline_access.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/page_offline_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_view.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:provider/provider.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;

class _Auth extends ControllerAuth {
  _Auth(LocalDataStore store, {required this.blocked})
    : super(localStore: store);
  bool blocked;
  @override
  bool get isLoggedIn => blocked;
  @override
  bool get accountVerificationBlocked => blocked;
  @override
  bool get accountVerificationFailed => blocked;
}

class _CountingStore extends LocalDataStore {
  _CountingStore(super.database) : super.withDatabase();

  int calendarReads = 0;
  bool failCalendarRead = false;
  Completer<void>? capturedCalendar;
  Completer<void>? releaseCalendar;
  Completer<void>? releaseHolidays;

  @override
  Future<List?> readDeviceHolidayYear(String language, int year) async {
    await releaseHolidays?.future;
    return super.readDeviceHolidayYear(language, year);
  }

  @override
  Future<List<Map<String, dynamic>>> calendarRowsInRange({
    required String owner,
    required String resource,
    required DateTime start,
    required DateTime end,
    bool includeCompleted = false,
  }) async {
    calendarReads++;
    if (failCalendarRead) throw StateError('Calendar read failed');
    final gate = releaseCalendar;
    final rows = await super.calendarRowsInRange(
      owner: owner,
      resource: resource,
      start: start,
      end: end,
      includeCompleted: includeCompleted,
    );
    if (gate != null) {
      capturedCalendar?.complete();
      await gate.future;
    }
    return rows;
  }
}

class _PendingCalendarReminders implements ControllerNotification {
  final started = Completer<void>();
  final result = Completer<bool>();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<bool> syncEventReminder({
    required EventItem event,
    String? previousEventId,
    bool initializeFirst = false,
    bool cancelOnly = false,
  }) {
    started.complete();
    return result.future;
  }
}

class _PendingReminderStartup implements ControllerNotification {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> initialize() {
    started.complete();
    return release.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Database db;
  late LocalDataStore store;
  late AppLocalizations loc;
  const account = 'local@example.test';

  setUp(() async {
    db = await databaseFactoryMemory.openDatabase('offline-entry-widget.db');
    store = LocalDataStore.withDatabase(db);
    loc = await AppLocalizations.delegate.load(const Locale('zh'));
  });

  test(
    'offline month retry preserves rows, coalesces taps and never changes month',
    () async {
      final countingStore = _CountingStore(db);
      final access = ControllerOfflineAccess(
        RepositoryOfflineProfiles(countingStore),
      );
      addTearDown(access.dispose);
      await countingStore.setPreferredLocation(
        account,
        DataStorageLocation.local,
      );
      await access.profiles.enroll(
        account: account,
        userId: 'offline-calendar-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: countingStore,
      );
      addTearDown(records.dispose);
      final controller = ControllerOfflineCalendar(records);
      addTearDown(controller.dispose);
      final first = DateTime(2026, 9);
      final day = DateTime(2026, 9, 15);
      final next = DateTime(2026, 10);
      await records.saveCalendarEvent(
        EventItem(id: 'kept', name: 'Kept', startDate: day),
        isNew: true,
      );
      await controller.goTo(first);
      countingStore.failCalendarRead = true;
      await controller.goTo(first);
      final retry = controller.visibleMonthRetry!;
      countingStore.failCalendarRead = false;
      final captured = countingStore.capturedCalendar = Completer<void>();
      final release = countingStore.releaseCalendar = Completer<void>();
      final readsBefore = countingStore.calendarReads;
      final pending = retry();
      await captured.future;
      await retry();
      expect(countingStore.calendarReads, readsBefore + 1);
      expect(controller.eventsOfDay(day).single.id, 'kept');

      countingStore.releaseCalendar = null;
      await controller.goTo(next);
      release.complete();
      await pending;
      expect(controller.month, next);
      expect(controller.error, isNull);

      // Even after going back to the original month and getting a new error,
      // the old button must not retry an unrelated request.
      countingStore.failCalendarRead = true;
      await controller.goTo(first);
      final readsAfterReturn = countingStore.calendarReads;
      await retry();
      expect(countingStore.calendarReads, readsAfterReturn);
      expect(controller.visibleMonthRetry, isNotNull);
    },
  );

  test(
    'opening the offline month does not wait for reminder startup',
    () async {
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      addTearDown(access.dispose);
      await store.setPreferredLocation(account, DataStorageLocation.local);
      await access.profiles.enroll(
        account: account,
        userId: 'offline-calendar-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final reminders = _PendingReminderStartup();
      final calendar = ControllerOfflineCalendar(
        records,
        notifications: reminders,
      );
      addTearDown(records.dispose);
      addTearDown(calendar.dispose);
      final opened = calendar.openVisibleMonth(
        const Locale('en'),
        reminderCloseText: 'Close',
      );
      await reminders.started.future;
      await opened;
      expect(calendar.loading, isFalse);
      expect(calendar.error, isNull);
      expect(reminders.release.isCompleted, isFalse);
      access.lock();
      reminders.release.complete();
      await Future<void>.delayed(Duration.zero);
    },
  );
  test(
    'late offline month cannot restore a deleted row to either calendar view',
    () async {
      final countingStore = _CountingStore(db);
      final access = ControllerOfflineAccess(
        RepositoryOfflineProfiles(countingStore),
      );
      addTearDown(access.dispose);
      await countingStore.setPreferredLocation(
        account,
        DataStorageLocation.local,
      );
      await access.profiles.enroll(
        account: account,
        userId: 'offline-calendar-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: countingStore,
      );
      addTearDown(records.dispose);
      final calendar = ControllerOfflineCalendar(records);
      addTearDown(calendar.dispose);
      final month = DateTime(2026, 10);
      final day = DateTime(2026, 10, 8);
      final event = EventItem(id: 'remove-me', name: 'Old', startDate: day);
      final kept = EventItem(id: 'keep-me', name: 'Kept', startDate: day);
      await records.saveCalendarEvent(event, isNew: true);
      await records.saveCalendarEvent(kept, isNew: true);
      await calendar.goTo(month);
      final dayRequest = calendar.beginDayOpen();
      await calendar.goTo(month);
      expect(dayRequest(), isTrue);
      await calendar.goTo(DateTime(month.year, month.month + 1));
      await calendar.goTo(month);
      expect(dayRequest(), isFalse);
      expect(calendar.beginDayOpen()(), isTrue);
      final week = calendar.grid
          .getWeeks(month)
          .indexWhere((week) => week.contains(day));
      Iterable<String> gridIds() => calendar.grid
          .eventRowsForWeek(month, week)
          .map((row) => row.event.id);
      expect(gridIds(), unorderedEquals([event.id, kept.id]));
      final readsBeforeOldRead = countingStore.calendarReads;
      countingStore.capturedCalendar = Completer<void>();
      countingStore.releaseCalendar = Completer<void>();
      final oldRead = calendar.goTo(month);
      await countingStore.capturedCalendar!.future;
      await calendar.delete(event);
      expect(gridIds(), [kept.id]);
      expect(calendar.eventsOfDay(day).map((row) => row.id), [kept.id]);
      countingStore.releaseCalendar!.complete();
      await oldRead;
      expect(countingStore.calendarReads, readsBeforeOldRead + 1);
      expect(gridIds(), [kept.id]);
      expect(calendar.eventsOfDay(day).map((row) => row.id), [kept.id]);

      final otherMonth = DateTime(2026, 6);
      final otherDay = DateTime(2026, 6, 8);
      final other = EventItem(
        id: 'before-holidays',
        name: 'Old',
        startDate: otherDay,
      );
      await records.saveCalendarEvent(other, isNew: true);
      await countingStore.writeDeviceHolidayYear('zh', 2026, [
        {'date': '2026-06-08', 'summary': 'Holiday'},
      ]);
      countingStore.releaseCalendar = null;
      final holidayGate = countingStore.releaseHolidays = Completer<void>();
      final visible = Completer<void>();
      void watch() {
        if (!visible.isCompleted &&
            calendar.eventsOfDay(otherDay).any((e) => e.id == other.id)) {
          visible.complete();
        }
      }

      calendar.addListener(watch);
      final pending = calendar.goTo(otherMonth);
      await visible.future.timeout(const Duration(seconds: 5));
      calendar.removeListener(watch);
      await calendar.delete(other);
      expect(calendar.eventsOfDay(otherDay), isEmpty);
      holidayGate.complete();
      await pending;
      expect(calendar.eventsOfDay(otherDay).single.isHoliday, isTrue);
    },
  );
  tearDown(() async {
    await db.close();
    await databaseFactoryMemory.deleteDatabase('offline-entry-widget.db');
  });

  Future<void> showApp(WidgetTester tester, {required bool blocked}) async {
    final auth = _Auth(store, blocked: blocked);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerAuth>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) =>
              AccountVerificationGate(child: child!, onRetry: () {}),
          home: Scaffold(
            body: blocked
                ? const Text('protected content')
                : const OfflineAccessButton(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final blocked in [true, false]) {
    testWidgets(
      'offline roster opens on the visible navigator (blocked=$blocked)',
      (tester) async {
        await tester.runAsync(() async {
          final now = DateTime.now().toUtc();
          await store.setPreferredLocation(account, DataStorageLocation.local);
          await store.replaceOfflineProfile(account, {
            'version': 1,
            'account': account,
            'user_id': 'local-id',
            'verified_at': now
                .subtract(const Duration(minutes: 1))
                .toIso8601String(),
            'expires_at': now.add(const Duration(days: 1)).toIso8601String(),
            'salt': 'test-credential',
          }, isCurrent: () => true);
        });
        await showApp(tester, blocked: blocked);
        await tester.tap(find.text(loc.offlineUseDevice));
        await tester.pumpAndSettle();
        expect(find.text(account), findsOneWidget);
        expect(find.text(loc.offlinePin), findsOneWidget);
        expect(find.text(loc.offlinePinSetupDirections), findsOneWidget);
        expect(find.text('protected content'), findsNothing);
        await tester.tap(find.text(loc.cancel));
        await tester.pumpAndSettle();
        expect(find.text(loc.offlinePin), findsNothing);
      },
    );
  }

  testWidgets('an empty local roster gives actionable guidance', (
    tester,
  ) async {
    await showApp(tester, blocked: false);
    await tester.tap(find.text(loc.offlineUseDevice));
    await tester.pumpAndSettle();
    expect(find.text(loc.offlineNoEligibleAccounts), findsOneWidget);
    expect(find.text(loc.offlinePinSetupDirections), findsOneWidget);
    expect(loc.offlinePinSetupDirections, contains('使用者選單 → 儲存位置'));
    expect(loc.offlinePinSetupDirections, contains(loc.offlineSetPin));
    expect(find.text(loc.offlinePin), findsNothing);
  });

  testWidgets('an empty day keeps its add action visible', (tester) async {
    final changes = ChangeNotifier();
    addTearDown(changes.dispose);
    var added = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CalendarDayView(
            date: DateTime(2026, 12, 8),
            changes: changes,
            scope: (changes: changes, isCurrent: () => true),
            events: () => const [],
            memorySource: (
              read: (_) async => <String>{},
              idForEvent: (event) => event.id,
              isCurrent: () => true,
            ),
            onAdd: (_) => added = true,
            actions: (_, _) => const CalendarDayActions(),
          ),
        ),
      ),
    );
    expect(find.text(loc.calendarDayEmpty), findsOneWidget);
    await tester.tap(find.byTooltip(loc.add));
    expect(added, isTrue);
  });

  test(
    'offline month revisits retain rows until refresh and clear on lock',
    () async {
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      addTearDown(access.dispose);
      await store.setPreferredLocation(account, DataStorageLocation.local);
      await access.profiles.enroll(
        account: account,
        userId: 'offline-calendar-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final controller = ControllerOfflineCalendar(
        ControllerOfflineRecords(access, access.active!, store: store),
      );
      addTearDown(controller.dispose);
      final originalDay = DateTime(2026, 9, 15);
      final movedDay = DateTime(2026, 10, 15);
      final event = EventItem(
        id: 'appointment',
        name: 'Appointment',
        account: account,
        startDate: originalDay,
      );
      await controller.save(event, isNew: true);
      await controller.goTo(originalDay);
      await controller.goTo(movedDay);
      final revisit = controller.goTo(originalDay);
      expect(controller.eventsOfDay(originalDay).single.id, event.id);
      await revisit;

      final copyDay = DateTime(2026, 10, 16);
      final copy = EventItem(
        id: 'copied-memory',
        name: 'Copied memory',
        account: account,
        startDate: copyDay,
      );
      await controller.save(copy, isNew: true);
      expect(controller.eventsOfDay(copyDay).single.id, copy.id);
      expect(controller.month, DateTime(2026, 9));

      final moved = event.copyWith(newStartDate: movedDay);
      await controller.save(moved, isNew: false);
      expect(controller.eventsOfDay(originalDay), isEmpty);
      expect(controller.eventsOfDay(movedDay).single.id, event.id);

      await controller.goTo(DateTime(2026, 11));
      await controller.goTo(DateTime(2026, 12));
      expect(controller.grid.hasMonthSnapshot('2026-10'), isFalse);
      final late = controller.goTo(movedDay);
      access.lock();
      expect(controller.eventsOfDay(movedDay), isEmpty);
      await late;
      expect(controller.grid.hasMonthSnapshot('2026-10'), isFalse);
    },
  );

  test(
    'offline edit publishes to both months before reminders or a stale read',
    () async {
      final store = _CountingStore(db);
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      addTearDown(access.dispose);
      await store.setPreferredLocation(account, DataStorageLocation.local);
      await access.profiles.enroll(
        account: account,
        userId: 'offline-calendar-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      addTearDown(records.dispose);
      final reminders = _PendingCalendarReminders();
      final calendar = ControllerOfflineCalendar(
        records,
        notifications: reminders,
      );
      addTearDown(calendar.dispose);
      final before = DateTime(2026, 9, 15);
      final after = DateTime(2026, 10, 15);
      final event = EventItem(id: 'move', name: 'Moved', startDate: before);
      await records.saveCalendarEvent(event, isNew: true);
      await calendar.goTo(after);
      await calendar.goTo(before);
      store.capturedCalendar = Completer<void>();
      store.releaseCalendar = Completer<void>();
      final staleRead = calendar.goTo(before);
      await store.capturedCalendar!.future;

      final save = calendar.save(
        event.copyWith(newStartDate: after),
        isNew: false,
      );
      await reminders.started.future;
      expect(reminders.result.isCompleted, isFalse);
      expect(calendar.eventsOfDay(before), isEmpty);
      expect(calendar.eventsOfDay(after).single.id, event.id);
      store.releaseCalendar!.complete();
      await staleRead;
      expect(calendar.eventsOfDay(before), isEmpty);
      expect(calendar.eventsOfDay(after).single.id, event.id);
      reminders.result.complete(false);
      expect(await save, isFalse);
      expect(calendar.eventsOfDay(after).single.id, event.id);
    },
  );

  test(
    'offline holiday retry replaces only the visible holiday records',
    () async {
      final store = _CountingStore(db);
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      addTearDown(access.dispose);
      await store.setPreferredLocation(account, DataStorageLocation.local);
      await access.profiles.enroll(
        account: account,
        userId: 'offline-holidays-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      final controller = ControllerOfflineCalendar(records);
      addTearDown(controller.dispose);
      final day = DateTime(2026, 9, 15);
      await controller.save(
        EventItem(
          id: 'plan',
          name: 'Personal plan',
          account: account,
          startDate: day,
        ),
        isNew: true,
      );
      await controller.goTo(day);
      final reads = store.calendarReads;
      expect(controller.visibleHolidaysUnavailable, isTrue);
      await controller.retryVisibleHolidays();
      expect(controller.visibleHolidaysUnavailable, isTrue);
      expect(store.calendarReads, reads);
      await store.writeDeviceHolidayYear('zh', 2026, [
        {'date': '2026-09-15', 'summary': 'Device holiday'},
      ]);
      final retry = controller.retryVisibleHolidays();
      expect(controller.retryingVisibleHolidays, isTrue);
      await Future.wait([retry, controller.retryVisibleHolidays()]);
      expect(controller.visibleHolidaysUnavailable, isFalse);
      expect(controller.retryingVisibleHolidays, isFalse);
      expect(store.calendarReads, reads);
      expect(
        controller.eventsOfDay(day).map((event) => event.name),
        unorderedEquals(['Personal plan', 'Device holiday']),
      );

      await controller.goTo(DateTime(2027, 9));
      expect(controller.visibleHolidaysUnavailable, isTrue);
      final stale = controller.visibleHolidayRetry!;
      await controller.goTo(day);
      await controller.goTo(DateTime(2027, 9));
      final readsBeforeStale = store.calendarReads;
      await stale();
      expect(controller.visibleHolidaysUnavailable, isTrue);
      expect(controller.retryingVisibleHolidays, isFalse);
      expect(store.calendarReads, readsBeforeStale);
      final late = controller.retryVisibleHolidays();
      access.lock();
      await late;
      expect(controller.retryingVisibleHolidays, isFalse);
      expect(controller.grid.hasMonthSnapshot('2027-09'), isFalse);
    },
  );

  test(
    'offline cross-month day opens before holidays and keeps deletions',
    () async {
      final store = _CountingStore(db);
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      addTearDown(access.dispose);
      await store.setPreferredLocation(account, DataStorageLocation.local);
      await access.profiles.enroll(
        account: account,
        userId: 'offline-cross-month-user',
        pin: '12345678',
        planEnd: null,
        isCurrent: () => true,
      );
      expect(await access.unlock(account, '12345678'), isTrue);
      final records = ControllerOfflineRecords(
        access,
        access.active!,
        store: store,
      );
      addTearDown(records.dispose);
      final calendar = ControllerOfflineCalendar(records);
      addTearDown(calendar.dispose);
      final day = DateTime(2026, 10, 15);
      await records.saveCalendarEvent(
        EventItem(
          id: 'cross-month-plan',
          name: 'Plan',
          account: account,
          startDate: day,
        ),
        isNew: true,
      );
      await calendar.goTo(DateTime(2026, 9));
      await store.writeDeviceHolidayYear('zh', 2026, [
        {'date': '2026-10-15', 'summary': 'Device holiday'},
      ]);
      final gate = store.releaseHolidays = Completer<void>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      final result = await calendar
          .readDayForOpen(day)
          .timeout(const Duration(seconds: 3));
      expect(result?.map((event) => event.name), ['Plan']);
      expect(gate.isCompleted, isFalse);
      await calendar.delete(result!.single);
      final holidayShown = Completer<void>();
      void check() {
        if (!holidayShown.isCompleted &&
            calendar.eventsOfDay(day).any((event) => event.isHoliday)) {
          holidayShown.complete();
        }
      }

      calendar.addListener(check);
      gate.complete();
      await holidayShown.future.timeout(const Duration(seconds: 3));
      calendar.removeListener(check);
      expect(calendar.eventsOfDay(day).map((event) => event.name), [
        'Device holiday',
      ]);
      expect(calendar.month, DateTime(2026, 9));
    },
  );

  test('offline month loading does not process due repeats', () async {
    final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
    addTearDown(access.dispose);
    await store.setPreferredLocation(account, DataStorageLocation.local);
    await access.profiles.enroll(
      account: account,
      userId: 'offline-repeat-test',
      pin: '12345678',
      planEnd: null,
      isCurrent: () => true,
    );
    expect(await access.unlock(account, '12345678'), isTrue);
    final records = ControllerOfflineRecords(
      access,
      access.active!,
      store: store,
    );
    final controller = ControllerOfflineCalendar(records);
    addTearDown(controller.dispose);
    final today = DateUtils.dateOnly(DateTime.now());
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    await records.saveCalendarEvent(
      EventItem.fromJson(
        json: {
          'id': 'due',
          'name': 'Due repeat',
          'start_date': today.toIso8601String(),
          'repeat_options': 'every_day',
        },
      ),
      isNew: true,
    );
    await controller.goTo(tomorrow);
    expect(controller.eventsOfDay(tomorrow), isEmpty);
    final visible = controller.month;
    await controller.checkRecurringEvents();
    expect(controller.month, visible);
    expect(controller.eventsOfDay(tomorrow).single.name, 'Due repeat');
    await controller.checkRecurringEvents();
    expect(controller.eventsOfDay(tomorrow), hasLength(1));
  });

  testWidgets(
    'offline day offers only memory selection and stays open after deletion',
    (tester) async {
      final access = ControllerOfflineAccess(RepositoryOfflineProfiles(store));
      var copyAttempts = 0;
      addTearDown(access.dispose);
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, 15);
      await tester.runAsync(() async {
        await store.setPreferredLocation(account, DataStorageLocation.local);
        await access.profiles.enroll(
          account: account,
          userId: 'offline-calendar-user',
          pin: '12345678',
          planEnd: null,
          isCurrent: () => true,
        );
        expect(await access.unlock(account, '12345678'), isTrue);
        for (final id in ['first', 'second']) {
          await store.put(
            owner: account,
            resource: 'calendar_events',
            id: id,
            data: {
              'id': id,
              'name': id,
              'account': account,
              'start_date': day.toIso8601String(),
              'end_date': day.toIso8601String(),
              if (id == 'first')
                'sub_events': [
                  {'id': 'sub', 'name': 'Local sub-event'},
                ],
            },
          );
        }
      });
      final calendar = ControllerOfflineCalendar(
        ControllerOfflineRecords(access, access.active!, store: store),
      );
      addTearDown(calendar.dispose);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: scaffoldMessengerKey,
          locale: const Locale('zh'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PageOfflineCalendar(
              controller: calendar,
              onCopy: (_, _) async {
                copyAttempts++;
              },
              onAccounting: (_, dayContext) async {
                await showDialog<void>(
                  context: dayContext,
                  builder: (dialog) => AlertDialog(
                    title: const Text('Pick an account'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: Text(loc.cancel),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('16').first);
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDayView), findsOneWidget);
      expect(find.text(loc.calendarDayEmpty), findsOneWidget);
      expect(
        find.widgetWithText(FilledButton, loc.addSchedule),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip(loc.close));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15').first);
      await tester.pumpAndSettle();
      final dayDialog = find.byType(CalendarDayView);
      expect(dayDialog, findsOneWidget);
      expect(find.textContaining('Local sub-event'), findsOneWidget);
      await tester.tap(
        find.descendant(of: dayDialog, matching: find.text('first')),
      );
      await tester.pumpAndSettle();
      expect(dayDialog, findsOneWidget);
      await tester.tap(find.byTooltip(loc.copyContent).first);
      await tester.pumpAndSettle();
      expect(copyAttempts, 1);
      expect(dayDialog, findsOneWidget);
      await tester.tap(find.byTooltip(loc.accountRecords).first);
      await tester.pumpAndSettle();
      expect(find.text('Pick an account'), findsOneWidget);
      await tester.tap(find.text(loc.cancel));
      await tester.pumpAndSettle();
      expect(dayDialog, findsOneWidget);
      expect(
        find.descendant(of: dayDialog, matching: find.byType(Checkbox)),
        findsNWidgets(2),
      );
      expect(find.byTooltip(loc.addToMemoryHint), findsNWidgets(2));
      expect(find.byTooltip(loc.eventCompleted), findsNothing);

      await tester.tap(find.byTooltip(loc.delete).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, loc.delete));
      await tester.pumpAndSettle();
      expect(dayDialog, findsOneWidget);
      expect(
        find.descendant(of: dayDialog, matching: find.byType(Checkbox)),
        findsOneWidget,
      );
      expect(find.byTooltip(loc.addToMemoryHint), findsOneWidget);
      expect(find.byTooltip(loc.eventCompleted), findsNothing);

      scaffoldMessengerKey.currentState!.clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(loc.setAlarm).first);
      await tester.pumpAndSettle();
      final reminder = find.widgetWithText(
        AlertDialog,
        loc.alarmDialogTitle,
        skipOffstage: false,
      );
      expect(reminder, findsOneWidget);
      await tester.tap(
        find.descendant(
          of: reminder,
          matching: find.widgetWithText(FilledButton, loc.confirm),
        ),
      );
      await tester.pumpAndSettle();
      expect(dayDialog, findsOneWidget);
      expect(find.text(loc.alarmSettingsSavedDeviceNotUpdated), findsOneWidget);
      expect(find.byTooltip(loc.addToMemoryHint), findsOneWidget);
      await tester.tap(find.byTooltip(loc.setAlarm).first);
      await tester.pumpAndSettle();
      expect(reminder, findsOneWidget);
      final dayContext = tester.element(dayDialog);
      final navigator = Navigator.of(dayContext);
      unawaited(
        navigator.push<void>(
          DialogRoute(
            context: dayContext,
            builder: (_) => const AlertDialog(content: Text('Sign-in prompt')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      access.lock();
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDayView, skipOffstage: false), findsNothing);
      expect(reminder, findsNothing);
      expect(find.text('Sign-in prompt'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('offline home cards do not need the cloud dashboard', (
    tester,
  ) async {
    final event = CalendarEvent(
      id: 'local-event',
      name: 'Home offline schedule',
      location: 'Local street',
      masterUrl: 'https://example.invalid',
      startDate: DateTime.now().add(const Duration(days: 1)),
    );
    String? completed;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: DashboardBody(
            onRefresh: () async {},
            sections: [
              TodayLifeOverviewCard(
                overview: (
                  events: [event],
                  scheduleReady: true,
                  scheduleLoading: false,
                  accounting: (
                    hasAccount: true,
                    ready: true,
                    loading: false,
                    total: 1234,
                  ),
                  points: (
                    hasAccount: false,
                    ready: true,
                    loading: false,
                    total: null,
                  ),
                  currency: 'TWD',
                ),
                onSchedulePressed: () {},
                onAccountingPressed: () {},
                onPointsPressed: () {},
                onAccountingQuickAdd: null,
                onPointsQuickAdd: null,
              ),
              TodayScheduleCard(
                isExpanded: true,
                onExpansionChanged: (_) {},
                events: [event],
                accountingAvailable: true,
                onComplete: (event) async => completed = event.id,
                onOpenCalendar: () {},
                referenceActions: (event) =>
                    WidgetsOfflineEventReference.schedule(
                      city: event.city,
                      location: event.location,
                      url: event.masterUrl,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(loc.todayLifeOverview), findsOneWidget);
    expect(find.text(loc.findRecommendedEvent), findsNothing);
    expect(find.text(loc.homeJourneyReviewHint), findsOneWidget);
    expect(find.text(loc.offlineCopyAddress), findsOneWidget);
    expect(find.text(loc.offlineCopyLink), findsOneWidget);
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(completed, event.id);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'schedule card distinguishes first failure from confirmed empty',
    (tester) async {
      var retries = 0;
      Future<void> show({
        required bool ready,
        required bool failed,
        required bool expanded,
      }) => tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: TodayScheduleCard(
              isExpanded: expanded,
              onExpansionChanged: (_) {},
              events: const [],
              hasSnapshot: ready,
              hasLoadFailed: failed,
              onRetry: () async {
                retries++;
              },
              onOpenCalendar: () {},
            ),
          ),
        ),
      );
      await show(ready: false, failed: true, expanded: false);
      await tester.pumpAndSettle();
      expect(find.text(loc.upcomingSchedule), findsOneWidget);
      expect(find.text(loc.dashboardShowingPrevious), findsNothing);
      expect(find.text('0'), findsNothing);
      expect(find.text(loc.noInfoAvailable), findsNothing);
      await tester.tap(find.text(loc.retry));
      expect(retries, 1);
      await show(ready: true, failed: false, expanded: false);
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      await show(ready: true, failed: false, expanded: true);
      await tester.pumpAndSettle();
      expect(find.text(loc.noInfoAvailable), findsOneWidget);
    },
  );

  testWidgets('schedule retry retains the last successfully loaded events', (
    tester,
  ) async {
    var retries = 0;
    final event = CalendarEvent(
      id: 'cached',
      name: 'Cached schedule',
      startDate: DateTime.now().add(const Duration(days: 1)),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: TodayScheduleCard(
            isExpanded: true,
            onExpansionChanged: (_) {},
            events: [event],
            hasLoadFailed: true,
            onRetry: () async {
              retries++;
            },
            onOpenCalendar: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Cached schedule'), findsOneWidget);
    expect(find.text(loc.dashboardShowingPrevious), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    expect(retries, 1);
    expect(find.textContaining('Cached schedule'), findsOneWidget);
  });

  testWidgets('retrying a dashboard section leaves other sections in place', (
    tester,
  ) async {
    var retries = 0;
    var wholePageRefreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: DashboardBody(
            onRefresh: () async {
              wholePageRefreshes++;
            },
            sections: [
              const Text('Accounting summary'),
              TodayScheduleCard(
                isExpanded: true,
                onExpansionChanged: (_) {},
                events: const [],
                hasLoadFailed: true,
                onRetry: () async {
                  retries++;
                },
                onOpenCalendar: () {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Accounting summary'), findsOneWidget);
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(retries, 1);
    expect(wholePageRefreshes, 0);
    expect(find.text('Accounting summary'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
