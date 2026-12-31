import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_holidays.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/service/service_weather.dart';

class _Model extends ModelCalendar {
  final requests = <Completer<List<EventItem>>>[];
  final months = <DateTime>[];
  final previews = <void Function(List<EventItem>)?>[];
  final holidayStatus = <void Function(bool)?>[];
  final holidayReads = <Completer<CalendarHolidaySnapshot>>[];
  int forcedHolidayReads = 0;
  final eventRetries = <DateTime>[];
  final dayReads = <Completer<List<EventItem>>>[];
  bool deferEvents = false;
}

class _Loader extends ServiceCalendarMonth {
  final _Model model;
  _Loader(this.model);
  @override
  Future<List<EventItem>> loadEvents(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
  }) async {
    model.eventRetries.add(query.month);
    if (model.deferEvents) {
      final request = Completer<List<EventItem>>();
      model.dayReads.add(request);
      return request.future;
    }
    return [];
  }

  @override
  Future<CalendarHolidaySnapshot> loadHolidays(ModelCalendarMonthQuery query) {
    final request = Completer<CalendarHolidaySnapshot>();
    model.holidayReads.add(request);
    return request.future;
  }

  @override
  Future<CalendarHolidaySnapshot> loadFreshHolidays(
    ModelCalendarMonthQuery query,
  ) {
    model.forcedHolidayReads++;
    return loadHolidays(query);
  }

  @override
  Future<List<EventItem>> loadMonth(
    ModelCalendarMonthQuery query, {
    bool Function()? shouldContinue,
    void Function(List<EventItem>)? onEventsReady,
    void Function(bool available)? onHolidayStatus,
  }) {
    final pending = Completer<List<EventItem>>();
    model.months.add(query.month);
    model.previews.add(onEventsReady);
    model.holidayStatus.add(onHolidayStatus);
    model.requests.add(pending);
    return pending.future;
  }
}

class _Notifications implements ControllerNotification {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Model model;
  late ControllerCalendar controller;
  late ProviderLocale locale;
  List<EventItem> rows() => [
    EventItem(id: 'old', name: 'Old', startDate: DateTime(2026, 10, 1)),
  ];

  test(
    'day taps share the pending month events including filler dates',
    () async {
      final month = DateTime(2026, 10);
      final filler = DateTime(2026, 9, 30);
      model.currentMonth = month;
      final fullRead = controller.reloadEvents();
      final first = controller.readDayForOpen(month);
      final second = controller.readDayForOpen(filler);
      expect(model.requests, hasLength(1));
      expect(model.eventRetries, isEmpty);
      final event = EventItem(id: 'filler', name: 'Filler', startDate: filler);
      model.previews.single!([event]);
      expect(await first, isEmpty);
      expect(await second, [event]);
      expect(model.requests.single.isCompleted, isFalse);
      model.requests.single.complete([event]);
      await fullRead;
      expect(model.eventRetries, isEmpty);
    },
  );

  test('a failed shared month read does not become an empty day', () async {
    final month = DateTime(2026, 10);
    model.currentMonth = month;
    final failure = expectLater(controller.reloadEvents(), throwsStateError);
    final dayFailure = expectLater(
      controller.readDayForOpen(month),
      throwsStateError,
    );
    model.requests.single.completeError(StateError('read failed'));
    await Future.wait([failure, dayFailure]);
    expect(model.eventRetries, isEmpty);
    expect(await controller.readDayForOpen(month), isEmpty);
    expect(model.eventRetries, [month]);
    for (final request in model.holidayReads) {
      request.complete((available: true, events: <EventItem>[]));
    }
  });
  setUp(() {
    model = _Model();
    locale = ProviderLocale(locale: const Locale('en'));
    controller = ControllerCalendar(
      modelCalendar: model,
      monthLoader: _Loader(model),
      serviceEvent: ServiceEvent(),
      auth: null,
      controllerNotification: _Notifications(),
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
  });

  test('returning to the same month never reactivates a day request', () async {
    final original = DateTime(2026, 10);
    final other = DateTime(2026, 11);
    model.currentMonth = original;
    for (final month in [
      DateTime(2026, 9),
      original,
      other,
      DateTime(2026, 12),
    ]) {
      model.cacheMonthEvents(month, []);
    }
    final request = controller.beginDayOpen();
    await controller.goToMonth(month: original);
    expect(request(), isTrue);
    await controller.goToMonth(month: other);
    await controller.goToMonth(month: original);
    expect(controller.currentMonth, original);
    expect(request(), isFalse);
    expect(controller.beginDayOpen()(), isTrue);
  });

  test(
    'holiday retry leaves current calendar records intact and skips an event reread',
    () async {
      final month = DateTime(2026, 10);
      model.currentMonth = month;
      final initial = controller.reloadEvents(month: month);
      model.holidayStatus.single!(false);
      model.requests.single.complete(rows());
      await initial;
      expect(controller.visibleHolidaysUnavailable, isTrue);
      expect(controller.visibleMonthLoad.failed, isFalse);
      final retry = controller.retryVisibleHolidays();
      expect(model.forcedHolidayReads, 1);
      expect(model.requests, hasLength(1));
      final holiday = EventItem(
        id: 'holiday',
        name: 'Holiday',
        startDate: DateTime(2026, 10, 1),
        isHoliday: true,
      );
      model.holidayReads.single.complete((available: true, events: [holiday]));
      await retry;
      expect(controller.visibleHolidaysUnavailable, isFalse);
      expect(
        model.getEventsOfDay(DateTime(2026, 10, 1)).map((event) => event.id),
        unorderedEquals(['holiday', 'old']),
      );
    },
  );

  test(
    'opening a known filler date never reads the neighbouring month',
    () async {
      final month = DateTime(2026, 10);
      final filler = DateTime(2026, 9, 30);
      model.currentMonth = month;
      model.cacheMonthEvents(month, []);
      expect(await controller.readDayForOpen(filler), isEmpty);
      expect(model.requests, isEmpty);
      expect(controller.currentMonth, month);
    },
  );

  test(
    'a missing day read can fail, then retry without moving the calendar',
    () async {
      final month = DateTime(2026, 10);
      final day = DateTime(2026, 9, 30);
      model.currentMonth = month;
      model.deferEvents = true;
      final failure = controller.readDayForOpen(day);
      final checked = expectLater(failure, throwsStateError);
      model.dayReads.single.completeError(StateError('not loaded'));
      await checked;
      expect(model.cachedEventsOfDay(day), isNull);
      final retry = controller.readDayForOpen(day);
      model.dayReads.last.complete([]);
      expect(await retry, isEmpty);
      expect(model.eventRetries, [DateTime(2026, 9), DateTime(2026, 9)]);
      model.holidayReads.single.complete((
        available: true,
        events: <EventItem>[],
      ));
      expect(controller.currentMonth, month);
    },
  );

  test(
    'day opens before holidays and a late merge preserves deletion',
    () async {
      final day = DateTime(2026, 9, 30);
      model.currentMonth = DateTime(2026, 10);
      model.deferEvents = true;
      final event = EventItem(id: 'deleted', name: 'Deleted', startDate: day);
      final peer = EventItem(id: 'peer', name: 'Peer', startDate: day);
      final opened = controller.readDayForOpen(day);
      model.dayReads.single.complete([event, peer]);
      expect(
        (await opened)!.map((e) => e.id),
        unorderedEquals(['deleted', 'peer']),
      );
      expect(model.holidayReads.single.isCompleted, isFalse);
      model.removeEvent(event);
      model.holidayReads.single.complete((
        available: true,
        events: [
          EventItem(
            id: 'holiday',
            name: 'Holiday',
            startDate: day,
            isHoliday: true,
          ),
        ],
      ));
      await Future<void>.delayed(Duration.zero);
      expect(
        model.cachedEventsOfDay(day)!.map((e) => e.id),
        unorderedEquals(['peer', 'holiday']),
      );
    },
  );

  test('month navigation reads an uncached destination', () async {
    final original = DateTime(2026, 10);
    final destination = DateTime(2026, 11);
    final event = EventItem(id: 'new', name: 'New', startDate: destination);
    model.currentMonth = original;
    final creation = controller.goToMonth(month: destination);
    expect(model.months.first, destination);
    model.requests.first.complete([event]);
    await creation;
    expect(controller.currentMonth, destination);
    for (final request in model.requests.skip(1)) {
      request.complete([]);
    }
    await Future<void>.delayed(Duration.zero);
  });

  test(
    'disposed calendar does not populate caches from a late request',
    () async {
      final request = controller.reloadEvents();
      controller.dispose();
      model.requests.single.complete(rows());
      await request;
      expect(model.cachedEventsOfDay(model.currentMonth), isNull);
      expect(controller.visibleMonthSnapshot ?? const [], isEmpty);
    },
  );

  test(
    'preview is visible in the grid before the complete month returns',
    () async {
      final month = DateTime(2026, 10);
      model.currentMonth = month;
      final pending = controller.reloadEvents(month: month);
      var updates = 0;
      controller.addListener(() => updates++);
      model.previews.single!(rows());
      expect(controller.visibleMonthSnapshot!.single.id, 'old');
      expect(model.eventRowsForWeek(month, 0).single.event.id, 'old');
      expect(model.getEventsOfDay(DateTime(2026, 10, 1)).single.id, 'old');
      expect(updates, 1);
      model.requests.single.complete([
        ...rows(),
        EventItem(
          id: 'holiday',
          name: 'Holiday',
          startDate: DateTime(2026, 10, 2),
          isHoliday: true,
        ),
      ]);
      await pending;
      expect(model.eventRowsForWeek(month, 0), hasLength(2));
    },
  );

  test(
    'published month stays usable and never replays a deleted event when holidays finish',
    () async {
      final month = DateTime(2026, 10);
      model.currentMonth = month;
      model.cacheMonthEvents(month, rows());
      final pending = controller.reloadEvents(month: month);
      final updated = EventItem(
        id: 'updated',
        name: 'Updated',
        startDate: month,
      );
      model.previews.single!([updated]);
      expect(controller.visibleEventsLoading, isFalse);
      expect(controller.visibleMonthSnapshot, [updated]);
      expect(await controller.readDayForOpen(month), [updated]);
      model.removeEvent(updated);
      controller.publishCompletedEvent('already-deleted', start: month);
      final holiday = EventItem(
        id: 'holiday',
        name: 'Holiday',
        startDate: month,
        isHoliday: true,
      );
      model.requests.single.complete([updated, holiday]);
      await pending;
      expect(controller.visibleMonthSnapshot, [holiday]);
      expect(model.requests, hasLength(1));
      expect(model.eventRetries, isEmpty);
    },
  );

  test('late previews cannot publish after scope reset', () async {
    final pending = controller.reloadEvents();
    controller.clearAll(notify: false);
    model.previews.single!(rows());
    expect(controller.visibleMonthSnapshot ?? const [], isEmpty);
    expect(model.cachedEventsOfDay(model.currentMonth), isNull);
    model.requests.single.complete(rows());
    await pending;
  });

  test('disposed calendar does not start another service read', () async {
    controller.dispose();
    await controller.reloadEvents();
    expect(model.requests, isEmpty);
  });

  test('leaving during month load does not start adjacent preload', () async {
    final pending = controller.goToMonth(month: DateTime(2026, 10));
    controller.dispose();
    model.requests.single.complete([]);
    await pending;
    expect(model.requests.length, 1);
  });

  test('reset during month load does not preload the old scope', () async {
    final pending = controller.goToMonth(month: DateTime(2026, 10));
    controller.clearAll(notify: false);
    model.requests.single.complete([]);
    await pending;
    expect(model.requests.length, 1);
  });

  test('rapid navigation keeps the latest pending month', () async {
    final october = controller.goToMonth(month: DateTime(2026, 10));
    final november = controller.goToMonth(month: DateTime(2026, 11));
    final february = controller.goToMonth(month: DateTime(2027, 2));
    expect(model.months, [DateTime(2026, 10)]);
    model.requests.first.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(model.months, [DateTime(2026, 10), DateTime(2027, 2)]);
    model.requests[1].complete([]);
    await Future.wait([october, november, february]);
    expect(controller.currentMonth, DateTime(2027, 2));
    expect(model.months, isNot(contains(DateTime(2026, 11))));
    for (final request in model.requests.skip(2)) {
      request.complete([]);
    }
  });

  test('old completion cannot unlock a newer month transition', () async {
    final old = controller.goToMonth(month: DateTime(2026, 10));
    controller.clearAll(notify: false);
    final fresh = controller.goToMonth(month: DateTime(2026, 11));
    expect(model.requests.length, 2);
    model.requests.first.complete([]);
    await old;
    final latest = controller.goToMonth(month: DateTime(2026, 12));
    expect(model.requests.length, 2);
    model.requests[1].complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(model.months.last, DateTime(2026, 12));
    expect(model.requests.length, 3);
    controller.dispose();
    model.requests[2].complete([]);
    await Future.wait([fresh, latest]);
  });

  test('active month still refreshes both adjacent months', () async {
    final pending = controller.goToMonth(month: DateTime(2026, 10));
    model.requests.first.complete([]);
    await pending;
    expect(model.months, [
      DateTime(2026, 10),
      DateTime(2026, 11),
      DateTime(2026, 9),
    ]);
    for (final request in model.requests.skip(1)) {
      request.complete([]);
    }
    await Future<void>.delayed(Duration.zero);
  });

  test(
    'background failures do not escape or clear the visible month',
    () async {
      final pending = controller.goToMonth(month: DateTime(2026, 10));
      model.requests.first.complete(rows());
      await pending;
      for (final request in model.requests.skip(1)) {
        request.completeError(StateError('preload unavailable'));
      }
      await Future<void>.delayed(Duration.zero);
      expect(controller.visibleMonthSnapshot!.single.id, 'old');
      expect(model.hasMonthSnapshot('2026-10'), isTrue);
      expect(controller.visibleMonthLoad, (loading: false, failed: false));
    },
  );

  test(
    'foreground failure preserves displayed rows and retries only that month',
    () async {
      final month = DateTime(2026, 10);
      model.currentMonth = month;
      model.cacheMonthEvents(month, rows());
      final pending = controller.reloadEvents();
      final failure = expectLater(pending, throwsStateError);
      expect(controller.visibleMonthLoad, (loading: true, failed: false));
      await controller.reloadEvents(month: month, notify: false);
      expect(model.requests, hasLength(1));
      expect(controller.visibleMonthSnapshot!.single.id, 'old');
      model.requests.first.completeError(StateError('load failed'));
      await failure;
      expect(controller.visibleMonthLoad, (loading: false, failed: true));
      expect(controller.visibleMonthSnapshot!.single.id, 'old');
      await controller.visibleMonthRetry!();
      expect(controller.visibleMonthLoad, (loading: false, failed: false));
      expect(controller.visibleMonthSnapshot ?? const [], isEmpty);
      expect(model.months, [month]);
      expect(model.eventRetries, [month]);
    },
  );

  test('month navigation keeps the failed month selected for retry', () async {
    final month = DateTime(2026, 10);
    final pending = controller.goToMonth(month: month);
    model.requests.first.completeError(StateError('load failed'));
    await pending;
    expect(controller.currentMonth, month);
    expect(controller.visibleMonthLoad, (loading: false, failed: true));
    expect(model.months, [month]);
  });

  test(
    'visible retry reads events alone and does not revive after switching away',
    () async {
      final month = DateTime(2026, 10);
      model.currentMonth = month;
      final pending = controller.reloadEvents();
      final initialFailure = expectLater(pending, throwsStateError);
      model.requests.single.completeError(StateError('load failed'));
      await initialFailure;
      final retry = controller.visibleMonthRetry!;
      await retry();
      expect(model.eventRetries, [month]);
      expect(model.holidayReads, isEmpty);
      expect(controller.visibleHolidaysUnavailable, isTrue);

      final failing = controller.reloadEvents();
      final nextFailure = expectLater(failing, throwsStateError);
      model.requests.last.completeError(StateError('load failed again'));
      await nextFailure;
      final stale = controller.visibleMonthRetry!;
      model.cacheMonthEvents(DateTime(2026, 11), []);
      final going = controller.goToMonth(month: DateTime(2026, 11));
      final returning = controller.goToMonth(month: month);
      // Synchronously mark both navigations before invoking the old callback.
      await stale();
      expect(model.eventRetries, [month]);
      await Future<void>.delayed(Duration.zero);
      for (final request in model.requests.where((r) => !r.isCompleted)) {
        request.complete([]);
      }
      await Future.wait([going, returning]);
    },
  );

  test('clearing scope rejects results from the previous generation', () async {
    final request = controller.reloadEvents();
    controller.clearAll(notify: false);
    model.requests.single.complete(rows());
    await request;
    expect(model.cachedEventsOfDay(model.currentMonth), isNull);
    expect(controller.visibleMonthSnapshot ?? const [], isEmpty);
  });

  test('holiday retry stays bound to the month visit and data scope', () async {
    final month = DateTime(2026, 10);
    model.currentMonth = month;
    final initial = controller.reloadEvents();
    model.holidayStatus.single!(false);
    model.requests.single.complete(rows());
    await initial;
    final oldRetry = controller.visibleHolidayRetry!;
    for (final cached in [
      DateTime(2026, 9),
      DateTime(2026, 11),
      DateTime(2026, 12),
    ]) {
      model.cacheMonthEvents(cached, []);
    }
    await controller.goToMonth(month: DateTime(2026, 11));
    await controller.goToMonth(month: month);
    await oldRetry();
    expect(model.holidayReads, isEmpty);
    final retry = controller.visibleHolidayRetry!();
    expect(model.holidayReads, hasLength(1));
    await controller.goToMonth(month: DateTime(2026, 11));
    model.holidayReads.single.complete((
      available: true,
      events: <EventItem>[],
    ));
    await retry;
    await controller.goToMonth(month: month);
    expect(controller.visibleHolidaysUnavailable, isTrue);
    final oldScope = controller.visibleHolidayRetry!;
    controller.clearAll(notify: false);
    await oldScope();
    expect(model.holidayReads, hasLength(1));
  });

  test('superseded same-month response is ignored before cache work', () async {
    final first = controller.reloadEvents();
    final second = controller.reloadEvents();
    model.requests[0].complete(rows());
    await first;
    expect(model.cachedEventsOfDay(model.currentMonth), isNull);
    controller.dispose();
    model.requests[1].complete([]);
    await second;
  });
}
