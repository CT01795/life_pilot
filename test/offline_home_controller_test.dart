import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/local_storage/controller_offline_home.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/utils/service/service_notification/service_notification_platform.dart';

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

class _CompletionNotifications implements ControllerNotification {
  final attempts = <String>[];
  bool success = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationResult> cancelAllEventReminders({
    required String eventId,
  }) async {
    attempts.add(eventId);
    return NotificationResult(success: success);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'offline completion returns a scoped retry for just its reminder',
    () async {
      final access = ValueNotifier(true);
      final reads = <OfflineHomeSection>[];
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [schedule, accounting, points],
        readSection: (section, _) async {
          reads.add(section);
          return summary(0);
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      final notifications = _CompletionNotifications();
      final result = await home.finishCompletion(
        const ModelEventCompletionResult(
          memorySaved: false,
          memoryAlreadyExists: true,
          incomeSaved: true,
          expenseSaved: false,
          pointsSaved: false,
        ),
        eventId: 'completed-event',
        notifications: notifications,
        isViewCurrent: () => true,
      );
      expect(result.scheduleSaved, isTrue);
      expect(result.memoryAlreadyExists, isTrue);
      expect(result.incomeSaved, isTrue);
      expect(reads, [schedule, accounting]);
      expect(notifications.attempts, ['completed-event']);
      notifications.success = true;
      expect(await result.retryReminder!(), isTrue);
      access.value = false;
      expect(await result.retryReminder!(), isFalse);
      expect(notifications.attempts, ['completed-event', 'completed-event']);
      expect(reads, [schedule, accounting]);
    },
  );

  test(
    'preview retry preserves totals and discards other accounts and locked results',
    () async {
      final access = ValueNotifier(true);
      var id = 'first';
      var amount = 100;
      var totalsReads = 0;
      final previews = <(String, Completer<List<DashboardLedgerRow>>)>[];
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [accounting],
        readSection: (_, _) async {
          totalsReads++;
          return (
            events: <CalendarEvent>[],
            accounting: {'id': id},
            points: null,
            currency: 'TWD',
            accountingToday: amount,
            pointsToday: 0,
          );
        },
        readPreview: (_, account, _, _) {
          final result = Completer<List<DashboardLedgerRow>>();
          previews.add((account, result));
          return result.future;
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      const old = (description: 'retained', group: null, value: 1);
      Future<void> settle() => Future<void>.delayed(Duration.zero);
      await home.refresh(accounting);
      expect(previews, isEmpty);
      expect(home.isLedgerExpanded(accounting), isFalse);
      home.setLedgerExpanded(accounting, true);
      expect(home.isLedgerExpanded(accounting), isTrue);
      home.setLedgerExpanded(accounting, true);
      previews.single.$2.complete([old]);
      await settle();

      amount = 120;
      await home.refresh(accounting);
      expect(home.ledgerCard(accounting).rows, [old]);
      expect(home.ledgerCard(accounting).preview.loading, isTrue);
      previews.last.$2.completeError(StateError('preview failed'));
      await settle();
      expect(home.ledgerCard(accounting).preview.failed, isTrue);
      expect(home.ledgerCard(accounting).summary.failed, isFalse);
      expect(home.ledgerCard(accounting).today, 120);
      final retry = home.retryLedgerPreview(accounting);
      expect(totalsReads, 2);
      final firstRetry = previews.last.$2;

      id = 'second';
      await home.refresh(accounting);
      expect(home.ledgerCard(accounting).rows, isEmpty);
      expect(previews.last.$1, 'second');
      firstRetry.complete([old]);
      await retry;
      expect(home.ledgerCard(accounting).rows, isEmpty);
      access.value = false;
      expect(home.isLedgerExpanded(accounting), isFalse);
      previews.last.$2.complete([old]);
      await settle();
      expect(home.ledgerCard(accounting).accountId, isNull);
      expect(home.ledgerCard(accounting).rows, isEmpty);
    },
  );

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
      final revision = home.ledgerCard(accounting).summaryRevision;
      amount++;
      await home.refresh(accounting);
      expect(home.ledgerCard(accounting).summaryRevision, isNot(revision));
      expect(current(), isTrue);
      final write = Completer<void>();
      final selection = home.changeLedgerSelection(accounting, () async {
        await write.future;
        return (id: 'account', name: null, currency: 'TWD');
      });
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
    'a committed selection remains the target when its summary fails',
    () async {
      final access = ValueNotifier(true);
      final pending = <Completer<OfflineHomeSummary>>[];
      final home = ControllerOfflineHome(
        accessChanges: access,
        canRead: () => access.value,
        sections: const [accounting],
        readSection: (_, _) {
          final read = Completer<OfflineHomeSummary>();
          pending.add(read);
          return read.future;
        },
      );
      addTearDown(access.dispose);
      addTearDown(home.dispose);
      final initial = home.refresh(accounting);
      pending.single.complete(summary(1));
      await initial;
      final stale = home.refresh(accounting);
      var writes = 0;
      final changed = home.changeLedgerSelection(accounting, () async {
        writes++;
        return (id: 'new', name: 'New wallet', currency: 'USD');
      });
      await Future<void>.delayed(Duration.zero);
      expect(home.ledgerSelection(accounting).$1, 'new');
      expect(home.ledgerCard(accounting).today, isNull);
      expect(home.ledgerCard(accounting).summaryRevision, isNull);
      pending.last.completeError(StateError('Summary unavailable'));
      await changed;
      pending[1].complete(summary(999));
      await stale;
      expect(home.ledgerCard(accounting).accountId, 'new');
      expect(home.ledgerCard(accounting).today, isNull);
      expect(home.ledgerCard(accounting).summary.failed, isTrue);
      final readCount = pending.length;
      await home.refreshLedgerIfSelected(
        OfflineHomeSection.accounting,
        'account',
      );
      expect(pending, hasLength(readCount));
      final retry = home.refreshLedgerIfSelected(
        OfflineHomeSection.accounting,
        'new',
      );
      expect(pending, hasLength(readCount + 1));
      pending.last.complete((
        events: <CalendarEvent>[],
        accounting: {'id': 'new', 'account': 'New wallet'},
        points: null,
        currency: 'USD',
        accountingToday: 7,
        pointsToday: 0,
      ));
      await retry;
      expect(home.ledgerCard(accounting).today, 7);
      expect(home.ledgerCard(accounting).summary.failed, isFalse);
      expect(writes, 1);
    },
  );
  test('a linked points change refreshes just the selected target', () async {
    final access = ValueNotifier(true);
    final reads = <OfflineHomeSection>[];
    var fail = true;
    final home = ControllerOfflineHome(
      accessChanges: access,
      canRead: () => access.value,
      sections: const [schedule, accounting, points],
      readSection: (section, _) async {
        reads.add(section);
        if (fail) throw StateError('Summary unavailable');
        return (
          events: <CalendarEvent>[],
          accounting: null,
          points: {'id': 'new-points'},
          currency: '',
          accountingToday: 0,
          pointsToday: 9,
        );
      },
    );
    addTearDown(access.dispose);
    addTearDown(home.dispose);
    await home.changeLedgerSelection(
      points,
      () async => (id: 'new-points', name: 'New points', currency: ''),
    );
    expect(home.ledgerCard(points).summaryRevision, isNull);
    await home.refreshLedgerIfSelected(points, 'old-points');
    expect(reads, [points]);
    fail = false;
    await home.refreshLedgerIfSelected(points, 'new-points');
    expect(reads, [points, points]);
    expect(home.ledgerCard(points).today, 9);
    expect(home.failed(points), isFalse);
  });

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
      await home.finishCompletion(
        const ModelEventCompletionResult(
          memorySaved: true,
          incomeSaved: false,
          expenseSaved: false,
          pointsSaved: false,
        ),
        eventId: 'schedule-only',
        notifications: null,
        isViewCurrent: () => access.value,
      );
      expect(reads, [schedule]);
      reads.clear();
      await home.finishCompletion(
        const ModelEventCompletionResult(
          memorySaved: false,
          incomeSaved: false,
          expenseSaved: true,
          pointsSaved: true,
        ),
        eventId: 'with-ledgers',
        notifications: null,
        isViewCurrent: () => access.value,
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
      final revision = home.ledgerCard(accounting).summaryRevision;
      fail = true;
      amount = 2;
      await home.refreshAll();
      expect(home.ledgerCard(accounting).today, 1);
      expect(home.ledgerCard(accounting).summaryRevision, revision);
      expect(home.failed(accounting), isTrue);
      expect(home.ledgerCard(points).today, 2);
      expect(home.failed(points), isFalse);

      calls.clear();
      fail = false;
      amount = 3;
      await home.refresh(accounting);
      expect(calls, [accounting]);
      expect(home.ledgerCard(accounting).today, 3);
      expect(home.failed(accounting), isFalse);
      expect(home.ledgerCard(points).today, 2);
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
    expect(home.ledgerCard(accounting).today, 2);
    expect(home.failed(accounting), isFalse);

    final beforeLock = home.refresh(accounting);
    access.value = false;
    expect(home.ledgerCard(accounting).summaryRevision, isNull);
    expect(home.loading(accounting), isFalse);
    access.value = true;
    reads[2].complete(summary(99));
    await beforeLock;
    expect(home.ledgerCard(accounting).summaryRevision, isNull);
  });
}
