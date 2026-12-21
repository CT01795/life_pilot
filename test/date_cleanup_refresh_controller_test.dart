import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';

void main() {
  test(
    'successful reads in the same cleanup module are not repeated',
    () async {
      const accounting = PersonalCleanupModule.accounting;
      var summary = 0;
      var usage = 0;
      var current = true;
      final plan = DateCleanupRefreshPlan(
        isCurrent: () => current,
        reads: {
          accounting: [
            () async => ++summary == 2,
            () async {
              usage++;
              return true;
            },
          ],
        },
      );
      expect(await plan.run({accounting}), {accounting});
      expect(await plan.run({accounting}), isEmpty);
      expect((summary, usage), (2, 1));
      current = false;
      expect(await plan.run({accounting}), {accounting});
      expect((summary, usage), (2, 1));
    },
  );

  test('post-cleanup retries only failed reminder IDs and modules', () async {
    const calendar = PersonalCleanupModule.calendar;
    const accounting = PersonalCleanupModule.accounting;
    final controller = ControllerDateCleanupFollowUp(
      {calendar, accounting},
      ['ok', 'busy', 'not-scheduled'],
    );
    final reads = <Set<PersonalCleanupModule>>[];
    final cancellations = <String>[];
    var current = true;
    Future<bool> run() => controller.run(
      isCurrent: () => current,
      initializeReminders: () async {},
      listReminders: () async => {'ok', 'busy'},
      cancelReminder: (id) async {
        cancellations.add(id);
        return id != 'busy' ||
            cancellations.where((id) => id == 'busy').length == 2;
      },
      refresh: (modules) async {
        reads.add(modules);
        return reads.length == 1 ? {calendar} : {};
      },
    );
    expect(await run(), isTrue);
    expect(controller.hasReminderFailures, isTrue);
    expect(controller.hasRefreshFailures, isTrue);
    current = false;
    expect(await run(), isFalse);
    expect(cancellations, ['ok', 'busy']);
    current = true;
    expect(await run(), isTrue);
    expect(cancellations, ['ok', 'busy', 'busy']);
    expect(reads, [
      {calendar, accounting},
      {calendar},
    ]);
    expect(controller.hasReminderFailures, isFalse);
    expect(controller.hasRefreshFailures, isFalse);
  });

  test('only the failed read is retried, with one refresh at a time', () async {
    const calendar = PersonalCleanupModule.calendar;
    const accounting = PersonalCleanupModule.accounting;
    final controller = ControllerDateCleanupFollowUp({
      calendar,
      accounting,
    }, []);
    final firstCalendar = Completer<bool>();
    final calls = <PersonalCleanupModule>[];
    Future<bool> refresh(PersonalCleanupModule module) async {
      calls.add(module);
      if (module == calendar &&
          calls.where((item) => item == calendar).length == 1) {
        return firstCalendar.future;
      }
      return true;
    }

    Future<Set<PersonalCleanupModule>> read(
      Set<PersonalCleanupModule> modules,
    ) => collectFailedCleanupRefreshes(modules, refresh);

    Future<bool> run() => controller.run(
      refresh: read,
      isCurrent: () => true,
      initializeReminders: () async =>
          fail('No reminders should be initialized'),
      cancelReminder: (_) async => fail('No reminders should be cancelled'),
    );
    final first = run();
    expect(await run(), isFalse);
    firstCalendar.completeError(StateError('calendar unavailable'));
    expect(await first, isTrue);
    expect(controller.hasRefreshFailures, isTrue);
    expect(await run(), isTrue);
    expect(calls, [calendar, accounting, calendar]);
    expect(controller.hasRefreshFailures, isFalse);
  });
}
