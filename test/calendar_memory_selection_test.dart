import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/event/model_event_item.dart';

void main() {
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
      final controller = ControllerCalendarMemorySelection((ids) async {
        reads.add(ids);
        return {'saved'};
      });
      addTearDown(controller.dispose);

      await controller.load({'saved', 'new'});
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
      final reopened = ControllerCalendarMemorySelection(
        (_) async => {'saved'},
      );
      addTearDown(reopened.dispose);
      await reopened.load({'saved'});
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
    final controller = ControllerCalendarMemorySelection((_) => read.future);
    addTearDown(controller.dispose);
    final saving = controller.setSelected('new', true, () => write.future);
    final loading = controller.load({'new'});
    write.complete(true);
    await saving;
    read.complete({});
    await loading;
    expect(controller.added('new'), isTrue);
  });

  test('closing a day ignores a pending status response', () async {
    final read = Completer<Set<String>>();
    final controller = ControllerCalendarMemorySelection((_) => read.future);
    var notifications = 0;
    controller.addListener(() => notifications++);
    final loading = controller.load({'saved'});
    final notificationsBeforeClose = notifications;
    controller.dispose();
    read.complete({'saved'});
    await loading;
    expect(controller.added('saved'), isFalse);
    expect(notifications, notificationsBeforeClose);
  });

  test(
    'new day rows are queried incrementally without clearing checks',
    () async {
      final reads = <Set<String>>[];
      final later = Completer<Set<String>>();
      final controller = ControllerCalendarMemorySelection((ids) async {
        reads.add(ids);
        return ids.contains('third') ? later.future : {'first', 'second'};
      });
      addTearDown(controller.dispose);
      await controller.load({'first', 'second'});
      await controller.setSelected('first', false, () async {
        fail('unchecking must not write');
      });
      final pending = controller.load({'first', 'second', 'third'});
      await controller.load({'first', 'second', 'third'});
      expect(reads, [
        {'first', 'second'},
        {'third'},
      ]);
      expect(controller.busy('second'), isFalse);
      expect(controller.busy('third'), isTrue);
      expect(controller.added('first'), isFalse);
      expect(controller.added('second'), isTrue);
      later.complete({'third'});
      await pending;
      expect(controller.added('first'), isFalse);
      expect(controller.added('second'), isTrue);
      expect(controller.added('third'), isTrue);
    },
  );
}
