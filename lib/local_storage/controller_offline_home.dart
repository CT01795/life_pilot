import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_today_life_overview.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_ledger_card.dart';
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
    this.readPreview,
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
    readPreview: (section, id, day, currency) async {
      final points = section == OfflineHomeSection.points;
      final rows = await records.readHomeLedgerPreview(
        points ? OfflineRecordKind.points : OfflineRecordKind.accounting,
        id,
        day,
        currency: points ? null : currency,
      );
      return List<DashboardLedgerRow>.unmodifiable([
        for (final row in rows)
          (
            description: parseStringValue(row['description']),
            group: parseOptionalStringValue(row['group']),
            value: points
                ? parseIntValue(row['value'])
                : parseNumValue(row['value']),
          ),
      ]);
    },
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
  final Future<List<DashboardLedgerRow>> Function(
    OfflineHomeSection,
    String,
    DateTime,
    String,
  )?
  readPreview;
  final List<OfflineHomeSection> sections;
  final _pending = <OfflineHomeSection, Object>{};
  final _failed = <OfflineHomeSection>{};
  final _revisions = <OfflineHomeSection, int>{};
  final _ledgerTargets = <OfflineHomeSection, OfflineHomeLedgerTarget>{};
  final _expandedLedgers = <OfflineHomeSection>{};
  final _previews =
      <
        OfflineHomeSection,
        ({
          (String, String, DateTime) scope,
          int? revision,
          Object token,
          DashboardLedgerStatus status,
          bool ready,
          List<DashboardLedgerRow> rows,
        })
      >{};
  OfflineHomeSummary _data = _empty;
  int _revision = 0;
  int _sessionRevision = 0;

  OfflineHomeSummary? get _summary =>
      _canRead() && _revisions.isNotEmpty ? _data : null;
  bool loading(OfflineHomeSection section) => _pending.containsKey(section);
  bool failed(OfflineHomeSection section) => _failed.contains(section);
  int? _revisionOf(OfflineHomeSection section) => _revisions[section];

  TodayLifeOverview get todayOverview {
    final data = _summary;
    TodayLedgerOverview ledger(OfflineHomeSection section, bool points) {
      final ready = data != null && _revisionOf(section) != null;
      final hasAccount = ledgerTarget(section) != null;
      return (
        hasAccount: hasAccount,
        ready: ready,
        loading: loading(section),
        total: ready && hasAccount
            ? (points ? data.pointsToday : data.accountingToday)
            : null,
      );
    }

    return (
      events: data?.events ?? const [],
      scheduleReady:
          data != null && _revisionOf(OfflineHomeSection.schedule) != null,
      scheduleLoading: loading(OfflineHomeSection.schedule),
      accounting: ledger(OfflineHomeSection.accounting, false),
      points: ledger(OfflineHomeSection.points, true),
      currency: data?.currency ?? '',
    );
  }

  DashboardLedgerCardState ledgerCard(OfflineHomeSection section) {
    final data = _summary;
    final points = section == OfflineHomeSection.points;
    final scope = _previewScope(section);
    final cached = _previews[section];
    final preview = cached?.scope == scope ? cached : null;
    final revision = data == null ? null : _revisionOf(section);
    return (
      accountId: ledgerTarget(section)?.id,
      currency: ledgerTarget(section)?.currency ?? '',
      today: revision == null
          ? null
          : (points ? data?.pointsToday : data?.accountingToday),
      total: null,
      summaryRevision: revision,
      summary: (loading: loading(section), failed: failed(section)),
      preview: preview?.status ?? (loading: false, failed: false),
      previewReady: preview?.ready == true,
      rows: preview?.rows ?? const [],
    );
  }

  (String, String, DateTime)? _previewScope(OfflineHomeSection section) {
    final data = _summary;
    if (data == null || section == OfflineHomeSection.schedule) return null;
    final points = section == OfflineHomeSection.points;
    final row = points ? data.points : data.accounting;
    final id = parseOptionalStringValue(row?['id']);
    if (id == null || id.isEmpty) return null;
    final day = _now();
    return (
      id,
      points ? '' : data.currency,
      DateTime(day.year, day.month, day.day),
    );
  }

  void setLedgerExpanded(OfflineHomeSection section, bool expanded) {
    if (notifierDisposed || !_canRead()) return;
    if (expanded) {
      if (!_expandedLedgers.add(section)) return;
      notifyListeners();
      unawaited(_loadPreview(section));
    } else if (_expandedLedgers.remove(section)) {
      notifyListeners();
    }
  }

  bool isLedgerExpanded(OfflineHomeSection section) =>
      _expandedLedgers.contains(section);

  Future<void> retryLedgerPreview(OfflineHomeSection section) =>
      _loadPreview(section, retry: true);

  Future<void> _loadPreview(
    OfflineHomeSection section, {
    bool retry = false,
  }) async {
    final read = readPreview;
    if (notifierDisposed ||
        read == null ||
        !_expandedLedgers.contains(section)) {
      return;
    }
    final scope = _previewScope(section);
    if (scope == null) return;
    final previous = _previews[section];
    final revision = _revisionOf(section);
    if (previous?.scope == scope &&
        previous?.revision == revision &&
        (!retry || previous?.status.loading == true)) {
      return;
    }
    final token = Object();
    var rows = previous?.scope == scope
        ? previous!.rows
        : <DashboardLedgerRow>[];
    var failed = false;
    final ready = previous?.scope == scope && previous?.ready == true;
    _previews[section] = (
      scope: scope,
      revision: revision,
      token: token,
      status: (loading: true, failed: false),
      ready: ready,
      rows: rows,
    );
    bool current() =>
        !notifierDisposed &&
        _previewScope(section) == scope &&
        identical(_previews[section]?.token, token);
    notifyListeners();
    if (!current()) return;
    try {
      rows = await read(section, scope.$1, scope.$3, scope.$2);
    } catch (_) {
      failed = true;
    } finally {
      if (current()) {
        _previews[section] = (
          scope: scope,
          revision: revision,
          token: token,
          status: (loading: false, failed: failed),
          ready: !failed || ready,
          rows: rows,
        );
        notifyListeners();
      }
    }
  }

  OfflineHomeLedgerTarget? ledgerTarget(OfflineHomeSection section) =>
      _canRead() ? _ledgerTargets[section] : null;

  (String?, int) ledgerSelection(OfflineHomeSection section) => (
    ledgerTarget(section)?.id,
    quickEntry.selectionRevision(points: section == OfflineHomeSection.points),
  );

  Future<void> changeLedgerSelection(
    OfflineHomeSection section,
    Future<OfflineHomeLedgerTarget?> Function() save,
  ) => quickEntry.runSelection(
    points: section == OfflineHomeSection.points,
    onChanged: notifyListeners,
    save: () async {
      final session = _sessionRevision;
      final target = await save();
      if (notifierDisposed || !_canRead() || session != _sessionRevision) {
        return;
      }
      if (_ledgerTargets[section]?.id != target?.id) {
        _revisions.remove(section);
        _previews.remove(section);
        final points = section == OfflineHomeSection.points;
        _data = (
          events: _data.events,
          accounting: points ? _data.accounting : null,
          points: points ? null : _data.points,
          currency: points ? _data.currency : '',
          accountingToday: points ? _data.accountingToday : 0,
          pointsToday: points ? 0 : _data.pointsToday,
        );
      }
      if (target == null) {
        _ledgerTargets.remove(section);
      } else {
        _ledgerTargets[section] = target;
      }
      await refresh(section);
    },
  );

  Future<void> refreshAll() async {
    final now = _now();
    await Future.wait([for (final section in sections) _refresh(section, now)]);
  }

  Future<void> refresh(OfflineHomeSection section) => _refresh(section, _now());

  Future<void> refreshLedgerIfSelected(
    OfflineHomeSection section,
    String id,
  ) async {
    if (section == OfflineHomeSection.schedule) return;
    final selection = ledgerSelection(section);
    final session = _sessionRevision;
    if (selection.$1 != id) return;
    await refresh(section);
    if (session == _sessionRevision &&
        ledgerSelection(section) == selection &&
        failed(section)) {
      throw StateError('Cannot refresh local ledger summary');
    }
  }

  Future<void> _refreshAfterCompletion(
    ModelEventCompletionResult result,
  ) async {
    final now = _now();
    await Future.wait([
      _refresh(OfflineHomeSection.schedule, now),
      if (result.incomeSaved || result.expenseSaved)
        _refresh(OfflineHomeSection.accounting, now),
      if (result.pointsSaved) _refresh(OfflineHomeSection.points, now),
    ]);
  }

  /// The transaction has already committed. Only the notification is retryable.
  Future<ModelEventCompletionResult> finishCompletion(
    ModelEventCompletionResult result, {
    required String eventId,
    required ControllerNotification? notifications,
    required bool Function() isViewCurrent,
  }) async {
    bool current() => !notifierDisposed && _canRead() && isViewCurrent();
    if (!current()) return result;
    unawaited(_refreshAfterCompletion(result));
    if (!result.scheduleSaved || notifications == null) return result;
    final retry =
        await ControllerDashboardEventCompletion.cancelCompletedReminder(
          () async {
            await notifications.initialize();
            if (!current()) return false;
            return (await notifications.cancelAllEventReminders(
              eventId: eventId,
            )).success;
          },
          isCurrent: current,
        );
    return retry == null ? result : result.withReminderRetry(retry);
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
      if (section != OfflineHomeSection.schedule) {
        final points = section == OfflineHomeSection.points;
        final row = points ? next.points : next.accounting;
        final id = parseOptionalStringValue(row?['id']);
        if (id == null || id.isEmpty) {
          _ledgerTargets.remove(section);
        } else {
          _ledgerTargets[section] = (
            id: id,
            name: parseOptionalStringValue(row?['account']),
            currency: points ? '' : next.currency,
          );
        }
        if (_previews[section]?.scope != _previewScope(section)) {
          _previews.remove(section);
        }
        unawaited(_loadPreview(section));
      }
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
    _sessionRevision++;
    quickEntry.resetSelections();
    _data = _empty;
    _pending.clear();
    _failed.clear();
    _revisions.clear();
    _ledgerTargets.clear();
    _previews.clear();
    _expandedLedgers.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _accessChanges.removeListener(_accessChanged);
    _previews.clear();
    super.dispose();
  }
}
