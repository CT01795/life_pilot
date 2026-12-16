import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';

typedef DateCleanupRefresh =
    Future<Set<PersonalCleanupModule>> Function(
      Set<PersonalCleanupModule> modules,
    );

/// A committed cleanup only retries reads, and only for modules still pending.
final class ControllerDateCleanupRefresh {
  ControllerDateCleanupRefresh(Set<PersonalCleanupModule> changed)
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
