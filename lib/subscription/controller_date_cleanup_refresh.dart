import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';

typedef DateCleanupRefresh =
    Future<Set<PersonalCleanupModule>> Function(
      Set<PersonalCleanupModule> modules,
    );

typedef DateCleanupRead = Future<bool> Function();

/// A cleanup module may have more than one visible consumer. Remember which
/// reads succeeded for this one cleanup, even when they share the same module.
final class DateCleanupRefreshPlan {
  DateCleanupRefreshPlan({
    required Map<PersonalCleanupModule, List<DateCleanupRead>> reads,
    required this._isCurrent,
  }) : _reads = {
         for (final entry in reads.entries) entry.key: List.of(entry.value),
       };

  final Map<PersonalCleanupModule, List<DateCleanupRead>> _reads;
  final bool Function() _isCurrent;

  Future<Set<PersonalCleanupModule>> run(Set<PersonalCleanupModule> modules) =>
      collectFailedCleanupRefreshes(modules, (module) async {
        if (!_isCurrent()) return false;
        final pending = _reads[module];
        if (pending == null || pending.isEmpty) return true;
        await Future.wait(
          pending.toList().map((read) async {
            try {
              if (_isCurrent() && await read() && _isCurrent()) {
                pending.remove(read);
              }
            } catch (_) {
              // Only the failed read stays pending.
            }
          }),
        );
        return _isCurrent() && pending.isEmpty;
      });
}

/// Follow-up work for an already committed deletion. It can never delete data.
final class ControllerDateCleanupFollowUp {
  ControllerDateCleanupFollowUp(
    Set<PersonalCleanupModule> changed,
    Iterable<String> calendarIds,
  ) : _refresh = _DateCleanupRefresh(changed),
      _pendingReminders = calendarIds.toSet();

  final _DateCleanupRefresh _refresh;
  final Set<String> _pendingReminders;
  bool _running = false;
  bool get hasRefreshFailures => _refresh.hasFailures;
  bool get hasReminderFailures => _pendingReminders.isNotEmpty;

  Future<bool> run({
    required DateCleanupRefresh refresh,
    required bool Function() isCurrent,
    required Future<void> Function() initializeReminders,
    required Future<bool> Function(String) cancelReminder,
    Future<Set<String>?> Function()? listReminders,
  }) async {
    if (_running || !isCurrent()) return false;
    _running = true;
    try {
      await Future.wait([
        _refresh.run(refresh, isCurrent: isCurrent),
        _cancelReminders(
          initializeReminders,
          cancelReminder,
          isCurrent,
          listReminders,
        ),
      ]);
      return isCurrent();
    } finally {
      _running = false;
    }
  }

  Future<void> _cancelReminders(
    Future<void> Function() initialize,
    Future<bool> Function(String) cancel,
    bool Function() isCurrent,
    Future<Set<String>?> Function()? list,
  ) async {
    if (!isCurrent() || _pendingReminders.isEmpty) return;
    try {
      await initialize();
    } catch (_) {
      return; // Retain all IDs for retry if the device service cannot start.
    }
    if (!isCurrent()) return;
    try {
      final scheduled = await list?.call();
      if (!isCurrent()) return;
      if (scheduled != null) _pendingReminders.retainAll(scheduled);
    } catch (_) {
      // Listing is optional; individual cancellations are still idempotent.
    }
    for (final id in _pendingReminders.toList()) {
      if (!isCurrent()) return;
      try {
        if (await cancel(id)) _pendingReminders.remove(id);
      } catch (_) {
        // Keep this ID, but continue with the other reminders.
      }
    }
  }
}

/// A committed cleanup only retries reads, and only for modules still pending.
final class _DateCleanupRefresh {
  _DateCleanupRefresh(Set<PersonalCleanupModule> changed)
    : _pending = Set.of(changed);

  Set<PersonalCleanupModule> _pending;
  bool _running = false;
  bool get hasFailures => _pending.isNotEmpty;

  Future<bool> run(
    DateCleanupRefresh refresh, {
    required bool Function() isCurrent,
  }) async {
    if (_running || !isCurrent()) return false;
    if (_pending.isEmpty) return true;
    _running = true;
    try {
      final failed = await refresh(Set.unmodifiable(_pending));
      if (!isCurrent()) return false;
      _pending = _pending.intersection(failed);
    } catch (_) {
      // If no per-module result is available, retain the previous pending set.
    } finally {
      _running = false;
    }
    return isCurrent();
  }
}

Future<Set<PersonalCleanupModule>> collectFailedCleanupRefreshes(
  Set<PersonalCleanupModule> modules,
  Future<bool> Function(PersonalCleanupModule) refresh,
) async {
  final results = await Future.wait(
    modules.map((module) async {
      try {
        return await refresh(module) ? null : module;
      } catch (_) {
        return module;
      }
    }),
  );
  return results.nonNulls.toSet();
}
