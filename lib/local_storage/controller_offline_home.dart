import 'package:flutter/foundation.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/value_parser.dart';

enum OfflineHomeSection { schedule, accounting, points }

class ControllerOfflineHome extends SafeChangeNotifier {
  final quickEntry = ControllerHomeQuickEntry();
  ControllerOfflineHome({
    required this._accessChanges,
    required this._canRead,
    required this.sections,
    required this._readSection,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    _accessChanges.addListener(_accessChanged);
  }

  factory ControllerOfflineHome.forRecords(
    ControllerOfflineRecords records, {
    DateTime Function()? now,
  }) => ControllerOfflineHome(
    now: now,
    accessChanges: records.access,
    canRead: () =>
        identical(records.access.active, records.profile) &&
        records.profile.validAt(DateTime.now()),
    sections: [
      OfflineHomeSection.schedule,
      OfflineHomeSection.accounting,
      if (records.profile.allowsModule('pointsRecord'))
        OfflineHomeSection.points,
    ],
    readSection: (section, now) async {
      if (section == OfflineHomeSection.schedule) {
        return (
          events: await records.readHomeSchedule(now),
          accounting: null,
          points: null,
          currency: '',
          accountingToday: 0,
          pointsToday: 0,
        );
      }
      final points = section == OfflineHomeSection.points;
      final ledger = await records.readHomeLedger(
        points ? OfflineRecordKind.points : OfflineRecordKind.accounting,
        now,
      );
      return (
        events: const <CalendarEvent>[],
        accounting: points ? null : ledger.account,
        points: points ? ledger.account : null,
        currency: ledger.currency,
        accountingToday: points ? 0 : ledger.total,
        pointsToday: points ? ledger.total.toInt() : 0,
      );
    },
  );

  static const OfflineHomeSummary _empty = (
    events: [],
    accounting: null,
    points: null,
    currency: '',
    accountingToday: 0,
    pointsToday: 0,
  );

  final Listenable _accessChanges;
  final DateTime Function() _now;
  final bool Function() _canRead;
  final Future<OfflineHomeSummary> Function(OfflineHomeSection, DateTime)
  _readSection;
  final List<OfflineHomeSection> sections;
  final _pending = <OfflineHomeSection, Object>{};
  final _failed = <OfflineHomeSection>{};
  final _revisions = <OfflineHomeSection, int>{};
  OfflineHomeSummary _data = _empty;
  int _revision = 0;

  OfflineHomeSummary? get summary =>
      _canRead() && _revisions.isNotEmpty ? _data : null;
  bool loading(OfflineHomeSection section) => _pending.containsKey(section);
  bool failed(OfflineHomeSection section) => _failed.contains(section);
  int? revisionOf(OfflineHomeSection section) => _revisions[section];

  (String?, int) ledgerSelection(OfflineHomeSection section) {
    final row = section == OfflineHomeSection.points
        ? summary?.points
        : summary?.accounting;
    return (
      parseOptionalStringValue(row?['id']),
      quickEntry.selectionRevision(
        points: section == OfflineHomeSection.points,
      ),
    );
  }

  Future<void> changeLedgerSelection(
    OfflineHomeSection section,
    Future<void> Function() save,
  ) => quickEntry.runSelection(
    points: section == OfflineHomeSection.points,
    onChanged: notifyListeners,
    save: () async {
      await save();
      await refresh(section);
    },
  );

  Future<void> refreshAll() async {
    final now = _now();
    await Future.wait([for (final section in sections) _refresh(section, now)]);
  }

  Future<void> refresh(OfflineHomeSection section) => _refresh(section, _now());

  Future<void> refreshAfterCompletion(ModelEventCompletionResult result) async {
    final now = _now();
    await Future.wait([
      _refresh(OfflineHomeSection.schedule, now),
      if (result.incomeSaved || result.expenseSaved)
        _refresh(OfflineHomeSection.accounting, now),
      if (result.pointsSaved) _refresh(OfflineHomeSection.points, now),
    ]);
  }

  Future<void> _refresh(OfflineHomeSection section, DateTime now) async {
    if (notifierDisposed || !_canRead() || !sections.contains(section)) return;
    final token = Object();
    _pending[section] = token;
    _failed.remove(section);
    notifyListeners();
    bool current() =>
        !notifierDisposed && _canRead() && identical(_pending[section], token);
    try {
      final next = await _readSection(section, now);
      if (!current()) return;
      _data = (
        events: section == OfflineHomeSection.schedule
            ? next.events
            : _data.events,
        accounting: section == OfflineHomeSection.accounting
            ? next.accounting
            : _data.accounting,
        points: section == OfflineHomeSection.points
            ? next.points
            : _data.points,
        currency: section == OfflineHomeSection.accounting
            ? next.currency
            : _data.currency,
        accountingToday: section == OfflineHomeSection.accounting
            ? next.accountingToday
            : _data.accountingToday,
        pointsToday: section == OfflineHomeSection.points
            ? next.pointsToday
            : _data.pointsToday,
      );
      _revisions[section] = ++_revision;
    } catch (_) {
      if (current()) _failed.add(section);
    } finally {
      if (current()) {
        _pending.remove(section);
        notifyListeners();
      }
    }
  }

  void _accessChanged() {
    if (_canRead()) return;
    quickEntry.resetSelections();
    _data = _empty;
    _pending.clear();
    _failed.clear();
    _revisions.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _accessChanges.removeListener(_accessChanged);
    super.dispose();
  }
}
