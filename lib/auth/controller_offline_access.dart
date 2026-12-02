import 'dart:async';

import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';

enum OfflineRecheck { unavailable, verified, signInRequired, revoked }

final class ControllerOfflineAccess extends SafeChangeNotifier {
  ControllerOfflineAccess(this.profiles);

  final RepositoryOfflineProfiles profiles;
  OfflineProfile? _active;
  OfflineProfile? get active => _active;
  Timer? _expiry;
  Timer? _poll;
  int _revision = 0;
  RefreshRequestCoordinator _rechecks = RefreshRequestCoordinator();
  int _recheckRevision = 0;
  bool _unlocking = false;
  final _revokedCredentials = <String>{};
  bool get onlineSignInRequired => _onlineSignInRequired;
  bool _onlineSignInRequired = false;
  Future<OfflineRecheck> Function(OfflineProfile)? verify;

  Future<bool> unlock(String account, String pin) async {
    if (_unlocking || active != null) return false;
    _unlocking = true;
    _onlineSignInRequired = false;
    final revision = ++_revision;
    try {
      final profile = await profiles.unlock(account, pin);
      if (notifierDisposed || revision != _revision || profile == null) {
        return false;
      }
      if (_revokedCredentials.contains(profile.credentialId)) return false;
      final result = await verify?.call(profile) ?? OfflineRecheck.unavailable;
      if (notifierDisposed || revision != _revision) return false;
      if (result != OfflineRecheck.unavailable) {
        if (result == OfflineRecheck.revoked) {
          _revokedCredentials.add(profile.credentialId);
          await profiles.remove(
            profile.account,
            credentialId: profile.credentialId,
          );
        }
        _onlineSignInRequired = true;
        return false;
      }
      if (!await profiles.retained(profile) || revision != _revision) {
        return false;
      }
      // The app must not silently fall back to another user's saved online
      // session after a local account switch, including after a cold restart.
      await profiles.store.setOfflineRequiresOnlineSignIn(true);
      if (notifierDisposed || revision != _revision) return false;
      _active = profile;
      final now = DateTime.now();
      final cutoff = profile.modules.values
          .whereType<DateTime>()
          .where((end) => end.isAfter(now))
          .fold(
            profile.expiresAt,
            (earliest, end) => end.isBefore(earliest) ? end : earliest,
          );
      _expiry = Timer(cutoff.difference(now), lock);
      _poll = Timer.periodic(
        const Duration(seconds: 30),
        (_) => unawaited(recheck()),
      );
      notifyListeners();
      return true;
    } finally {
      _unlocking = false;
    }
  }

  void assertActive(OfflineProfile profile) {
    if (!identical(active, profile) || !profile.validAt(DateTime.now())) {
      throw StateError('offline_session_locked');
    }
  }

  Future<void> confirmActive(OfflineProfile profile) async {
    assertActive(profile);
    if (!await profiles.retained(profile)) {
      if (identical(active, profile)) lock();
      throw StateError('offline_session_locked');
    }
    assertActive(profile);
  }

  Future<void> recheck({bool force = false}) {
    final profile = active;
    final callback = verify;
    if (profile == null || callback == null || notifierDisposed) {
      return Future.value();
    }
    if (!profile.validAt(DateTime.now())) {
      lock();
      return Future.value();
    }
    final reads = _rechecks;
    if (force && reads.isRunning) _recheckRevision++;
    return reads.run(() async {
      if (!identical(active, profile) || !identical(reads, _rechecks)) return;
      await _readStatus(profile, callback, _recheckRevision);
    }, force: force);
  }

  Future<void> _readStatus(
    OfflineProfile profile,
    Future<OfflineRecheck> Function(OfflineProfile) callback,
    int revision,
  ) async {
    try {
      await confirmActive(profile);
      final outcome = await callback(profile);
      if (!identical(active, profile) || notifierDisposed) return;
      if (outcome == OfflineRecheck.revoked) {
        // A confirmed revocation must not wait for storage or a queued retry.
        _revokedCredentials.add(profile.credentialId);
        lock();
        await profiles.remove(
          profile.account,
          credentialId: profile.credentialId,
        );
        return;
      }
      if (revision == _recheckRevision &&
          outcome != OfflineRecheck.unavailable) {
        lock();
      }
    } catch (_) {
      // Transient disk or network errors cannot extend the offline lease.
    }
  }

  void lock() {
    _revision++;
    _recheckRevision++;
    _rechecks = RefreshRequestCoordinator();
    _expiry?.cancel();
    _poll?.cancel();
    if (_active == null) return;
    _active = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _revision++;
    _expiry?.cancel();
    _poll?.cancel();
    _active = null;
    super.dispose();
  }
}
