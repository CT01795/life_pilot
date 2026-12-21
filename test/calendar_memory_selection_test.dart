import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event_transfer.dart';

List<EventItem> _rows(Iterable<String> ids) => [
  for (final id in ids) EventItem(id: id, name: id),
];

ControllerCalendarMemorySelection _bind(
  ValueNotifier<List<EventItem>> events,
  Future<Set<String>> Function(Set<String>) read,
) {
  addTearDown(events.dispose);
  return ControllerCalendarMemorySelection.forDay(
    read,
    changes: events,
    events: () => events.value,
    isCurrent: () => true,
  );
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test(
    'same event ID under different owners keeps separate memories',
    () async {
      const viewer = 'me@example.test';
      final own = EventItem(id: 'same', account: viewer);
      final first = EventItem(id: 'same', account: ' First@example.test ');
      final second = EventItem(id: 'same', account: 'second@example.test');
      String key(EventItem event) =>
          ServiceEventTransfer.calendarMemoryId(event, viewer);
      final events = ValueNotifier([own, first, second]);
      addTearDown(events.dispose);
      final binding = ControllerCalendarMemorySelection.forDay(
        (ids) async {
          expect(ids, {own.id, key(first), key(second)});
          expect(ids, hasLength(3));
          return {key(first)};
        },
        changes: events,
        events: () => events.value,
        isCurrent: () => true,
        memoryIdForEvent: key,
      );
      addTearDown(binding.dispose);
      await _settle();
      expect(key(own), own.id);
      expect(binding.added(key(first)), isTrue);
      expect(binding.added(key(second)), isFalse);
      expect(binding.added(key(own)), isFalse);
      expect(key(first.copyWith(newAccount: 'first@example.test')), key(first));
      final saved = ServiceEventTransfer.calendarMemorySnapshot(
        second,
        DateTime(2026, 10),
        viewer,
      );
      expect(saved.id, key(second));
      expect(saved.account, viewer);
    },
  );

  test('day binding looks up only new events and stops on close', () async {
    final events = ValueNotifier([EventItem(id: 'first', name: 'First')]);
    addTearDown(events.dispose);
    final reads = <Set<String>>[];
    final late = Completer<Set<String>>();
    final binding = ControllerCalendarMemorySelection.forDay(
      (ids) async {
        reads.add(ids);
        return ids.contains('next') ? late.future : ids;
      },
      changes: events,
      events: () => events.value,
      isCurrent: () => true,
    );
    await Future<void>.delayed(Duration.zero);
    expect(binding.added('first'), isTrue);
    events.value = [...events.value, EventItem(id: 'next', name: 'Next')];
    expect(reads, [
      {'first'},
      {'next'},
    ]);
    binding.dispose();
    late.complete({'next'});
    events.value = [EventItem(id: 'after', name: 'After')];
    await Future<void>.delayed(Duration.zero);
    expect(reads, hasLength(2));
    expect(binding.added('next'), isFalse);
  });

  test(
    'existing memories are loaded by ID and cannot be added twice',
    () async {
      final reads = <Set<String>>[];
      final controller = _bind(ValueNotifier(_rows(['saved', 'new'])), (
        ids,
      ) async {
        reads.add(ids);
        return {'saved'};
      });
      addTearDown(controller.dispose);

      await _settle();
      expect(reads.single, {'saved', 'new'});
      expect(controller.added('saved'), isTrue);
      await controller.setSelected(
        'saved',
        true,
        () async => fail('must not resave'),
      );
      await controller.setSelected(
        'saved',
        false,
        () async => fail('must not write'),
      );
      expect(controller.added('saved'), isFalse);
      final reopened = _bind(
        ValueNotifier(_rows(['saved'])),
        (_) async => {'saved'},
      );
      addTearDown(reopened.dispose);
      await _settle();
      expect(reopened.added('saved'), isTrue);

      final saving = Completer<bool>();
      final operation = controller.setSelected(
        'new',
        true,
        () => saving.future,
      );
      expect(controller.busy('new'), isTrue);
      expect(controller.added('new'), isFalse);
      await controller.setSelected(
        'new',
        true,
        () async => fail('must not save concurrently'),
      );
      saving.complete(true);
      await operation;
      expect(controller.added('new'), isTrue);
      expect(controller.busy('new'), isFalse);
    },
  );

  test('an old lookup cannot undo a memory saved during the read', () async {
    final read = Completer<Set<String>>();
    final write = Completer<bool>();
    final events = ValueNotifier(<EventItem>[]);
    final controller = _bind(events, (_) => read.future);
    addTearDown(controller.dispose);
    final saving = controller.setSelected('new', true, () => write.future);
    events.value = _rows(['new']);
    write.complete(true);
    await saving;
    read.complete({});
    await _settle();
    expect(controller.added('new'), isTrue);
  });

  test('closing a day ignores a pending status response', () async {
    final read = Completer<Set<String>>();
    final controller = _bind(
      ValueNotifier(_rows(['saved'])),
      (_) => read.future,
    );
    var notifications = 0;
    controller.addListener(() => notifications++);
    final notificationsBeforeClose = notifications;
    controller.dispose();
    read.complete({'saved'});
    await _settle();
    expect(controller.added('saved'), isFalse);
    expect(notifications, notificationsBeforeClose);
  });

  test(
    'new day rows are queried incrementally without clearing checks',
    () async {
      final reads = <Set<String>>[];
      final later = Completer<Set<String>>();
      final events = ValueNotifier(_rows(['first', 'second']));
      final controller = _bind(events, (ids) async {
        reads.add(ids);
        return ids.contains('third') ? later.future : {'first', 'second'};
      });
      addTearDown(controller.dispose);
      await _settle();
      await controller.setSelected('first', false, () async {
        fail('unchecking must not write');
      });
      events.value = _rows(['first', 'second', 'third']);
      events.value = _rows(['first', 'second', 'third']);
      expect(reads, [
        {'first', 'second'},
        {'third'},
      ]);
      expect(controller.busy('second'), isFalse);
      expect(controller.busy('third'), isTrue);
      expect(controller.added('first'), isFalse);
      expect(controller.added('second'), isTrue);
      later.complete({'third'});
      await _settle();
      expect(controller.added('first'), isFalse);
      expect(controller.added('second'), isTrue);
      expect(controller.added('third'), isTrue);
    },
  );
}
