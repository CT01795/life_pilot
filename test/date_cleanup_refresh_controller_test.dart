import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';

void main() {
  test('only the failed read is retried, with one refresh at a time', () async {
    const calendar = PersonalCleanupModule.calendar;
    const accounting = PersonalCleanupModule.accounting;
    final controller = ControllerDateCleanupRefresh({calendar, accounting});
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

    final first = controller.run(read, isCurrent: () => true);
    expect(await controller.run(read, isCurrent: () => true), isFalse);
    firstCalendar.completeError(StateError('calendar unavailable'));
    expect(await first, isTrue);
    expect(controller.hasFailures, isTrue);
    expect(await controller.run(read, isCurrent: () => true), isTrue);
    expect(calls, [calendar, accounting, calendar]);
    expect(controller.hasFailures, isFalse);
  });
}
