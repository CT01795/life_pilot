import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/subscription/controller_admin_quota_free_periods.dart';
import 'package:life_pilot/subscription/model_quota_free_period.dart';

void main() {
  for (final fails in [false, true]) {
    test('post-write refresh ignores old completion (error=$fails)', () async {
      final reads = <Completer<List<QuotaFreePeriod>>>[];
      final controller = ControllerAdminQuotaFreePeriods(() {
        final result = Completer<List<QuotaFreePeriod>>();
        reads.add(result);
        return result.future;
      });
      addTearDown(controller.dispose);
      final first = controller.load();
      final forced = controller.load(force: true);
      expect(controller.load(force: true), same(forced));
      expect(reads, hasLength(1));
      if (fails) {
        reads.first.completeError(StateError('old read'));
      } else {
        reads.first.complete([
          QuotaFreePeriod.fromJson({'period_id': 'old'}),
        ]);
      }
      await first;
      await Future<void>.delayed(Duration.zero);
      expect(controller.periods, isEmpty);
      expect(controller.failed, isFalse);
      expect(reads, hasLength(2));
      reads.last.complete([
        QuotaFreePeriod.fromJson({'period_id': 'fresh'}),
      ]);
      await forced;
      expect(controller.periods.single.id, 'fresh');
      expect(controller.loading, isFalse);
    });
  }
}
