import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar_event_ordering.dart';
import 'package:life_pilot/calendar/model_calendar_month_query.dart';
import 'package:life_pilot/calendar/service_calendar_month.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';

class _Events extends ServiceEvent {
  final response = Completer<List<EventItem>?>();
  int calls = 0;
  bool failSynchronously = false;
  void Function()? onRead;
  String? owner;
  String? table;
  DataStorageLocation? storage;
  DateTime? start, end;
  bool Function()? active;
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
    calls++;
    owner = inputUser;
    table = tableName;
    storage = storageLocation;
    start = dateS;
    end = dateE;
    active = shouldContinue;
    onRead?.call();
    if (failSynchronously) throw StateError('synchronous events');
    return response.future;
  }
}

ModelCalendarMonthQuery _query(DataStorageLocation? storage) =>
    ModelCalendarMonthQuery(
      month: DateTime(2026, 10),
      start: DateTime(2026, 9, 27),
      end: DateTime(2026, 10, 31),
      account: 'owner@example.com',
      storage: storage,
      locale: const Locale('ja'),
      tableName: TableNames.calendarEvents,
    );

void main() {
  for (final eventFails in [false, true]) {
    for (final lateFailure in [false, true]) {
      test(
        'synchronous ${eventFails ? 'event' : 'holiday'} failure observes its sibling (late error=$lateFailure)',
        () async {
          final source = _Events()..failSynchronously = eventFails;
          final holiday = Completer<List<EventItem>>();
          var holidayCalls = 0;
          final loader = ServiceCalendarMonth(
            serviceEvent: source,
            holidays: (_, _, _) {
              holidayCalls++;
              if (!eventFails) throw StateError('synchronous holidays');
              return holiday.future;
            },
          );
          final previews = <List<EventItem>>[];
          final status = <bool>[];
          final pending = loader.loadMonth(
            _query(null),
            onEventsReady: previews.add,
            onHolidayStatus: status.add,
          );
          expect(source.calls, 1);
          expect(holidayCalls, 1);
          final event = EventItem(id: 'event', name: 'event');
          final problem = eventFails || lateFailure
              ? expectLater(pending, throwsStateError)
              : null;
          if (eventFails) {
            await problem;
            if (lateFailure) {
              holiday.completeError(StateError('late holiday'));
            } else {
              holiday.complete([]);
            }
          } else if (lateFailure) {
            source.response.completeError(StateError('late events'));
          } else {
            source.response.complete([event]);
          }
          if (problem == null) {
            expect(await pending, [event]);
            expect(previews.single, [event]);
            expect(status, [false]);
          } else {
            await problem;
            expect(previews, isEmpty);
          }
          expect(source.active!(), isFalse);
        },
      );
    }
  }

  test(
    'both synchronous failures are observed without an unhandled error',
    () async {
      final source = _Events()..failSynchronously = true;
      var calls = 0;
      final loader = ServiceCalendarMonth(
        serviceEvent: source,
        holidays: (_, _, _) {
          calls++;
          throw StateError('holidays');
        },
      );
      await expectLater(loader.loadMonth(_query(null)), throwsStateError);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      expect(source.active!(), isFalse);
    },
  );

  test(
    'scope invalidated inside event service prevents unsent holiday read',
    () async {
      var active = true, holidayCalls = 0;
      final source = _Events()..onRead = () => active = false;
      final loader = ServiceCalendarMonth(
        serviceEvent: source,
        holidays: (_, _, _) async {
          holidayCalls++;
          return [];
        },
      );
      final previews = <List<EventItem>>[];
      final pending = loader.loadMonth(
        _query(null),
        shouldContinue: () => active,
        onEventsReady: previews.add,
      );
      expect(holidayCalls, 0);
      source.response.complete([EventItem(id: 'old', name: 'old')]);
      expect(await pending, isEmpty);
      expect(previews, isEmpty);
      expect(source.active!(), isFalse);
    },
  );

  test(
    'preview callback failure closes reads and observes late holiday error',
    () async {
      final source = _Events();
      final holiday = Completer<List<EventItem>>();
      final loader = ServiceCalendarMonth(
        serviceEvent: source,
        holidays: (_, _, _) => holiday.future,
      );
      final checked = expectLater(
        loader.loadMonth(
          _query(null),
          onEventsReady: (_) => throw StateError('preview'),
        ),
        throwsStateError,
      );
      source.response.complete([]);
      await checked;
      expect(source.active!(), isFalse);
      holiday.completeError(StateError('late holiday'));
      await Future<void>.delayed(Duration.zero);
    },
  );

  late _Events events;
  late Completer<List<EventItem>> holidays;
  late ServiceCalendarMonth service;
  late List<(DateTime, DateTime, Locale)> holidayCalls;
  setUp(() {
    events = _Events();
    holidays = Completer<List<EventItem>>();
    holidayCalls = [];
    service = ServiceCalendarMonth(
      serviceEvent: events,
      holidays: (start, end, locale) {
        holidayCalls.add((start, end, locale));
        return holidays.future;
      },
    );
  });

  for (final storage in [
    DataStorageLocation.cloud,
    DataStorageLocation.local,
    null,
  ]) {
    test(
      'forwards snapshot and calendar grid bounds with storage=$storage',
      () async {
        final query = _query(storage);
        final pending = service.loadMonth(query);
        expect(events.calls, 1);
        expect(events.owner, query.account);
        expect(events.table, query.tableName);
        expect(events.storage, storage);
        expect(events.start, query.start);
        expect(events.end, query.end);
        expect(holidayCalls.single, (
          DateTime(2026, 9, 25),
          DateTime(2026, 11, 2),
          const Locale('ja'),
        ));
        events.response.complete([]);
        holidays.complete([]);
        expect(await pending, isEmpty);
      },
    );
  }

  test(
    'event and holiday requests start concurrently and merge once ready',
    () async {
      var complete = false;
      final pending = service.loadMonth(_query(DataStorageLocation.cloud)).then(
        (value) {
          complete = true;
          return value;
        },
      );
      expect(events.calls, 1);
      expect(holidayCalls.length, 1);
      final event = EventItem(id: 'event', name: 'event');
      final holiday = EventItem(
        id: 'holiday',
        name: 'holiday',
        isHoliday: true,
      );
      events.response.complete([event]);
      await Future<void>.delayed(Duration.zero);
      expect(complete, false);
      holidays.complete([holiday]);
      expect(await pending, [event, holiday]);
    },
  );

  test('inactive scope starts neither event nor holiday query', () async {
    expect(
      await service.loadMonth(_query(null), shouldContinue: () => false),
      isEmpty,
    );
    expect(events.calls, 0);
    expect(holidayCalls, isEmpty);
  });

  test(
    'events publish before slow holidays and final result includes both',
    () async {
      final previews = <List<EventItem>>[];
      final pending = service.loadMonth(
        _query(null),
        onEventsReady: previews.add,
      );
      final event = EventItem(id: 'event', name: 'event');
      events.response.complete([event]);
      await Future<void>.delayed(Duration.zero);
      expect(previews.single, [event]);
      final holiday = EventItem(id: 'holiday', name: 'holiday');
      holidays.complete([holiday]);
      expect(await pending, [event, holiday]);
    },
  );

  test(
    'stale event preview is suppressed while holidays are pending',
    () async {
      var active = true;
      final previews = <List<EventItem>>[];
      final pending = service.loadMonth(
        _query(null),
        shouldContinue: () => active,
        onEventsReady: previews.add,
      );
      active = false;
      events.response.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(previews, isEmpty);
      holidays.complete([]);
      expect(await pending, isEmpty);
    },
  );

  test('scope predicate is forwarded and late results are discarded', () async {
    var active = true;
    final pending = service.loadMonth(
      _query(null),
      shouldContinue: () => active,
    );
    expect(events.active!(), true);
    active = false;
    expect(events.active!(), false);
    events.response.complete([EventItem(id: 'old', name: 'old')]);
    holidays.complete([EventItem(id: 'holiday', name: 'holiday')]);
    expect(await pending, isEmpty);
  });

  test('null event result still retains holidays', () async {
    final pending = service.loadMonth(_query(null));
    events.response.complete(null);
    final holiday = EventItem(id: 'holiday', name: 'holiday');
    holidays.complete([holiday]);
    expect(await pending, [holiday]);
  });

  test(
    'event failure returns without waiting for the holiday response',
    () async {
      final previews = <List<EventItem>>[];
      final pending = service.loadMonth(
        _query(null),
        onEventsReady: previews.add,
      );
      final checked = expectLater(pending, throwsStateError);
      events.response.completeError(StateError('events'));
      await checked;
      expect(events.active!(), isFalse);
      holidays.completeError(StateError('late holiday failure'));
      await Future<void>.delayed(Duration.zero);
      expect(previews, isEmpty);
    },
  );

  test(
    'successful completion also closes the service read predicate',
    () async {
      final pending = service.loadMonth(_query(null));
      expect(events.active!(), isTrue);
      events.response.complete([]);
      holidays.complete([]);
      await pending;
      expect(events.active!(), isFalse);
    },
  );

  test(
    'a holiday failure does not invalidate the events already published',
    () async {
      final previews = <List<EventItem>>[];
      final status = <bool>[];
      final pending = service.loadMonth(
        _query(null),
        onEventsReady: previews.add,
        onHolidayStatus: status.add,
      );
      final event = EventItem(id: 'preview', name: 'preview');
      events.response.complete([event]);
      await Future<void>.delayed(Duration.zero);
      expect(previews.single, [event]);
      holidays.completeError(StateError('holidays'));
      expect(await pending, [event]);
      expect(status, [false]);
      expect(events.active!(), isFalse);
      expect(previews.length, 1);
    },
  );

  test(
    'event failure remains visible to caller rather than becoming empty data',
    () async {
      final result = expectLater(
        service.loadMonth(_query(null)),
        throwsStateError,
      );
      events.response.completeError(StateError('read failed'));
      holidays.complete([]);
      await result;
    },
  );

  test('pure ordering preserves schedule rules without mutating input', () {
    EventItem row(
      String id,
      DateTime? day,
      TimeOfDay? time,
      String city,
      String place,
    ) => EventItem(
      id: id,
      name: id,
      startDate: day,
      startTime: time,
      city: city,
      location: place,
    );
    final day = DateTime(2026, 10, 20);
    const time = TimeOfDay(hour: 9, minute: 0);
    final rows = [
      row('z', day, time, 'B', 'A'),
      row('before', day.subtract(const Duration(days: 1)), time, 'Z', 'Z'),
      row('no-time', day, null, 'A', 'A'),
      row('b', day, time, 'A', 'A'),
      row('a', day, time, 'A', 'A'),
      row('place', day, time, 'A', 'B'),
      row('no-date', null, null, '', ''),
    ];
    final original = List.of(rows);
    final ordered = ModelCalendarEventOrdering.ordered(rows);
    expect(ordered.map((event) => event.id), [
      'before',
      'a',
      'b',
      'place',
      'z',
      'no-time',
      'no-date',
    ]);
    expect(rows, original);
    expect(ordered.first, same(original[1]));
  });
}
