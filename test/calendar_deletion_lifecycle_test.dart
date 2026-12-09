import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/service_weather.dart';

class _Auth extends ControllerAuth {
  String account = 'one@example.com';
  DataStorageLocation storage = DataStorageLocation.cloud;
  @override
  String get currentAccount => account;
  @override
  DataStorageLocation get preferredStorage => storage;
}

class _Service extends ServiceEvent {
  final dayReads = <(DateTime?, DateTime?)>[];
  final dayRows = Completer<List<EventItem>?>();
  final completion = Completer<void>();
  final deleted = Completer<void>();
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
  Future<void> setCalendarCompletion({
    required String account,
    required String id,
    required bool completed,
    required DataStorageLocation storage,
    required bool Function() isCurrent,
  }) => completion.future;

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

class _Notifications implements ControllerNotification {
  final cancelled = <String>[];
  Completer<void>? pending;
  Set<String>? reminderIds;
  final completed = <bool>[];
  bool failDeviceUpdate = false;
  bool deviceUpdated = true;
  @override
  Future<bool> syncEventReminder({
    required EventItem event,
    String? previousEventId,
    bool initializeFirst = false,
    bool cancelOnly = false,
  }) async {
    completed.add(event.isCompleted);
    if (failDeviceUpdate) throw StateError('Scheduling failed');
    return deviceUpdated;
  }

  @override
  Future<Set<String>?> pendingReminderEventIds() async => reminderIds;
  @override
  Future<NotificationResult> cancelAllEventReminders({
    required String eventId,
  }) async {
    cancelled.add(eventId);
    await pending?.future;
    return NotificationResult(success: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
  setUp(() {
    auth = _Auth();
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
    model.setEvents([event]);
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
  tearDown(() {
    if (!controller.notifierDisposed) controller.dispose();
    locale.dispose();
    auth.dispose();
  });

  test(
    'saving empty reminders patches cached days without rereading a month',
    () async {
      notifications.failDeviceUpdate = true;
      model.currentMonth = DateTime(2026, 10);
      model.cacheMonthEvents(model.currentMonth, [event]);
      model.updateCompletion(event.id, true);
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

  test(
    'completion changes cached rows only after a successful write',
    () async {
      final month = DateTime(2026, 10);
      model.cacheMonthEvents(month, [event]);
      final pending = controller.setCompleted(event, true);
      expect(model.events.single.isCompleted, isFalse);
      expect(notifications.completed, isEmpty);
      service.completion.complete();
      await pending;
      expect(model.getEventsOfDay(event.startDate!).single.isCompleted, isTrue);
      expect(notifications.completed, [true]);
    },
  );

  test(
    'completion failure neither changes the row nor its reminders',
    () async {
      final pending = controller.setCompleted(event, true);
      final assertion = expectLater(pending, throwsStateError);
      service.completion.completeError(StateError('denied'));
      await assertion;
      expect(model.events.single.isCompleted, isFalse);
      expect(notifications.completed, isEmpty);
    },
  );

  test('saved completion stays checked when device reminders fail', () async {
    notifications.deviceUpdated = false;
    final withReminder = EventItem(
      id: event.id,
      name: event.name,
      account: event.account,
      startDate: event.startDate,
      reminderOptions: [CalendarReminderOption.fifteenMin],
    );
    model.cacheMonthEvents(DateTime(2026, 10), [withReminder]);
    final pending = controller.setCompleted(withReminder, true);
    service.completion.complete();
    expect(await pending, isFalse);
    expect(model.getEventsOfDay(event.startDate!).single.isCompleted, isTrue);
    expect(notifications.completed, [true]);
  });

  test('only confirmed deletion cancels reminder and updates model', () async {
    final pending = controller.deleteEvent(event);
    expect(service.owner, 'one@example.com');
    expect(notifications.cancelled, isEmpty);
    expect(model.events, [event]);
    service.deleted.complete();
    await pending;
    expect(notifications.cancelled, ['event']);
    expect(model.events, isEmpty);
  });

  test('failed deletion preserves reminders and visible data', () async {
    final pending = controller.deleteEvent(event);
    final result = expectLater(pending, throwsStateError);
    service.deleted.completeError(StateError('denied'));
    await result;
    expect(notifications.cancelled, isEmpty);
    expect(model.events, [event]);
  });

  test(
    'late month read cannot restore a deleted row or discard its peers',
    () async {
      final month = DateTime(2026, 10);
      final kept = EventItem(id: 'kept', name: 'kept', startDate: month);
      controller.currentMonth = month;
      model.setEvents([event, kept]);
      model.cacheMonthEvents(month, [event, kept]);
      final old = controller.reloadEvents();
      final deletion = controller.deleteEvent(event);
      service.deleted.complete();
      await deletion;
      loader.pending.complete([event, kept]);
      await old;
      expect(model.events, [kept]);
      expect(model.getEventsOfDay(month), [kept]);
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
        final replacement = EventItem(id: event.id, name: 'new');
        model.setEvents([replacement]);
        var updates = 0;
        controller.addListener(() => updates++);
        service.deleted.complete();
        await pending;
        expect(notifications.cancelled, ['event']);
        expect(model.events, [replacement]);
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
      final replacement = EventItem(id: event.id, name: 'new');
      model.setEvents([replacement]);
      notifications.pending!.complete();
      await pending;
      expect(model.events, [replacement]);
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
      expect(model.events, [event]);
      await controller.deleteEvent(event);
      expect(service.calls, 1);
    },
  );
}
