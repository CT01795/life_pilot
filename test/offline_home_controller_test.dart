import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/controller_offline_home.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';

const accounting = OfflineHomeSection.accounting;
const points = OfflineHomeSection.points;
const schedule = OfflineHomeSection.schedule;

OfflineHomeSummary summary(int amount) => (
  events: [],
  accounting: {'id': 'account'},
  points: {'id': 'points'},
  currency: 'TWD',
  accountingToday: amount,
  pointsToday: amount,
);

void main() {
  test(
    'failed ledger selection unblocks quick entry without refreshing',
    () async {
      final access = ValueNotifier(true);
      var reads = 0;
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [accounting],
        readSection: (_, _) async {
          reads++;
          return summary(1);
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      await home.refresh(accounting);
      await expectLater(
        home.changeLedgerSelection(accounting, () async {
          throw StateError('write failed');
        }),
        throwsStateError,
      );
      expect(home.quickEntry.switchingLedger(points: false), isFalse);
      expect(home.ledgerSelection(accounting).$1, 'account');
      expect(reads, 1);
    },
  );
  test(
    'quick entry survives refresh of the same ledger, not a selection or session change',
    () async {
      final access = ValueNotifier(true);
      var amount = 1;
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [accounting],
        readSection: (_, _) async => summary(amount),
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      await home.refresh(accounting);
      bool Function() capture() => ControllerHomeQuickEntry.captureSelection(
        readSelection: () => home.ledgerSelection(accounting),
        isSessionCurrent: () => access.value,
      );
      final current = capture();
      final revision = home.revisionOf(accounting);
      amount++;
      await home.refresh(accounting);
      expect(home.revisionOf(accounting), isNot(revision));
      expect(current(), isTrue);
      final write = Completer<void>();
      final selection = home.changeLedgerSelection(
        accounting,
        () => write.future,
      );
      expect(current(), isFalse);
      expect(home.quickEntry.switchingLedger(points: false), isTrue);
      expect(home.quickEntry.switchingLedger(points: true), isFalse);
      var opened = false;
      await home.quickEntry.runForLedger(
        points: false,
        open: () async {
          opened = true;
        },
      );
      expect(opened, isFalse);
      await home.quickEntry.runForLedger(
        points: true,
        open: () async {
          opened = true;
        },
      );
      expect(opened, isTrue);
      write.complete();
      await selection;
      expect(home.quickEntry.switchingLedger(points: false), isFalse);
      final afterSelection = capture();
      access.value = false;
      expect(afterSelection(), isFalse);
    },
  );
  test(
    'completion refreshes schedule and only the changed ledger sections',
    () async {
      final access = ValueNotifier(true);
      final reads = <OfflineHomeSection>[];
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [schedule, accounting, points],
        readSection: (section, _) async {
          reads.add(section);
          return summary(1);
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      await home.refreshAfterCompletion(
        const ModelEventCompletionResult(
          memorySaved: true,
          incomeSaved: false,
          expenseSaved: false,
          pointsSaved: false,
        ),
      );
      expect(reads, [schedule]);
      reads.clear();
      await home.refreshAfterCompletion(
        const ModelEventCompletionResult(
          memorySaved: false,
          incomeSaved: false,
          expenseSaved: true,
          pointsSaved: true,
        ),
      );
      expect(reads, [schedule, accounting, points]);
    },
  );

  test(
    'refresh failure preserves only previously read data; retry is scoped',
    () async {
      final access = ValueNotifier(true);
      final calls = <OfflineHomeSection>[];
      var fail = false;
      var amount = 1;
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [schedule, accounting, points],
        readSection: (section, _) async {
          calls.add(section);
          if (fail && section == accounting) throw StateError('read failed');
          return summary(amount);
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      await home.refreshAll();
      final revision = home.revisionOf(accounting);
      fail = true;
      amount = 2;
      await home.refreshAll();
      expect(home.summary!.accountingToday, 1);
      expect(home.revisionOf(accounting), revision);
      expect(home.failed(accounting), isTrue);
      expect(home.summary!.pointsToday, 2);
      expect(home.failed(points), isFalse);

      calls.clear();
      fail = false;
      amount = 3;
      await home.refresh(accounting);
      expect(calls, [accounting]);
      expect(home.summary!.accountingToday, 3);
      expect(home.failed(accounting), isFalse);
      expect(home.summary!.pointsToday, 2);
    },
  );

  test('superseded errors and previous unlock results never publish', () async {
    final access = ValueNotifier(true);
    final reads = <Completer<OfflineHomeSummary>>[];
    final home = ControllerOfflineHome(
      accessChanges: access,
      canRead: () => access.value,
      sections: const [accounting],
      readSection: (section, _) {
        final read = Completer<OfflineHomeSummary>();
        reads.add(read);
        return read.future;
      },
    );
    addTearDown(access.dispose);
    addTearDown(home.dispose);
    final first = home.refresh(accounting);
    final second = home.refresh(accounting);
    reads[1].complete(summary(2));
    await second;
    reads[0].completeError(StateError('obsolete'));
    await first;
    expect(home.summary!.accountingToday, 2);
    expect(home.failed(accounting), isFalse);

    final beforeLock = home.refresh(accounting);
    access.value = false;
    expect(home.summary, isNull);
    expect(home.loading(accounting), isFalse);
    access.value = true;
    reads[2].complete(summary(99));
    await beforeLock;
    expect(home.summary, isNull);
  });
}
