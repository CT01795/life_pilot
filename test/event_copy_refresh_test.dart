import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/model_event_copy.dart';

void main() {
  test(
    'refresh retries only the failed read after a successful copy',
    () async {
      var active = true;
      var listReads = 0;
      var usageReads = 0;
      final refresh = EventCopyRefresh(() => active, [
        () async {
          listReads++;
        },
        () async {
          if (++usageReads == 1) throw StateError('offline');
        },
      ]);
      await refresh.run();
      expect(refresh.canRetry, isTrue);
      await refresh.run();
      expect((listReads, usageReads), (1, 2));
      expect(refresh.canRetry, isFalse);

      final stale = EventCopyRefresh(() => active, [
        () async {
          listReads++;
        },
      ]);
      active = false;
      await stale.run();
      expect(stale.canRetry, isFalse);
      expect(listReads, 1);
    },
  );

  test('local copy lists only authorized local destinations', () {
    expect(localEventCopyDestinations((_) => true), [
      EventCopyDestination.calendar,
      EventCopyDestination.memory,
    ]);
    expect(
      localEventCopyDestinations(
        (name) => name == EventCopyDestination.memory.tableName,
      ),
      [EventCopyDestination.memory],
    );
  });
}
