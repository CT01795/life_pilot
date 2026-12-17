import 'package:flutter/foundation.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';

final class ControllerPersonalDateCleanup {
  ControllerPersonalDateCleanup(ControllerAuth auth, this._repository)
    : _auth = auth,
      _access = null,
      _profile = null,
      account = auth.currentAccount,
      storage = auth.preferredStorage,
      revision = auth.personalDataRevision;

  ControllerPersonalDateCleanup.offline(
    ControllerOfflineAccess access,
    OfflineProfile profile,
    this._repository,
  ) : _auth = null,
      _access = access,
      _profile = profile,
      account = profile.account,
      storage = DataStorageLocation.local,
      revision = 0;

  final ControllerAuth? _auth;
  final ControllerOfflineAccess? _access;
  final OfflineProfile? _profile;
  final RepositoryPersonalDateCleanup _repository;
  final String? account;
  final DataStorageLocation storage;
  final int revision;
  Listenable get changes => _access ?? _auth!;

  PersonalDateCleanupAttempt prepare(
    DateTime cutoff,
    Set<PersonalCleanupModule> modules,
  ) => PersonalDateCleanupAttempt._(this, cutoff, Set.unmodifiable(modules));

  bool get sameAccountAndStorage {
    if (_profile case final profile?) {
      return identical(_access!.active, profile) &&
          profile.validAt(DateTime.now());
    }
    final auth = _auth!;
    return !auth.notifierDisposed &&
        !auth.isAnonymous &&
        account != null &&
        account!.isNotEmpty &&
        auth.currentAccount == account &&
        auth.preferredStorage == storage;
  }

  bool get isCurrent =>
      sameAccountAndStorage &&
      (_auth == null ||
          !_auth.accountVerificationBlocked &&
              _auth.personalDataRevision == revision);

  Set<PersonalCleanupModule> get allowedModules => {
    for (final module in PersonalCleanupModule.values)
      if (_profile == null || module.resources.every(_profile.allowsResource))
        module,
  };

  Future<PersonalDateCleanupPreview> run(
    DateTime cutoff, {
    required Set<PersonalCleanupModule> modules,
    String? confirmedToken,
  }) async {
    final selected = Set<PersonalCleanupModule>.unmodifiable(modules);
    void guard() {
      if (!isCurrent) throw StateError('Personal cleanup scope changed');
      if (selected.isEmpty || !allowedModules.containsAll(selected)) {
        throw StateError('Personal cleanup module not authorized');
      }
    }

    guard();
    if (_profile case final profile?) {
      await _access!.confirmActive(profile);
      guard();
      return _repository.runOffline(
        profile: profile,
        cutoff: cutoff,
        modules: selected,
        ensureCurrent: guard,
        confirmedToken: confirmedToken,
      );
    }
    return _repository.run(
      owner: account!,
      storage: storage,
      cutoff: cutoff,
      modules: selected,
      ensureCurrent: guard,
      confirmedToken: confirmedToken,
    );
  }
}

/// A single selection survives preview retries. Each preview is a one-use
/// confirmation, and a stale token can only lead back to preview.
final class PersonalDateCleanupAttempt {
  PersonalDateCleanupAttempt._(this._controller, this.cutoff, this.modules);

  final ControllerPersonalDateCleanup _controller;
  final DateTime cutoff;
  final Set<PersonalCleanupModule> modules;
  PersonalDateCleanupPreview? _latest;
  int _read = 0;
  bool _applying = false;

  Future<PersonalDateCleanupPreview> preview() async {
    if (_applying) throw StateError('Cleanup already applying');
    final request = ++_read;
    _latest = null;
    final result = await _controller.run(cutoff, modules: modules);
    if (!_controller.isCurrent || request != _read) {
      throw StateError('Cleanup preview no longer current');
    }
    return _latest = result;
  }

  Future<PersonalDateCleanupPreview> confirm(
    PersonalDateCleanupPreview preview,
  ) async {
    if (!_controller.isCurrent ||
        _applying ||
        !identical(_latest, preview) ||
        !preview.hasChanges ||
        preview.token.isEmpty) {
      throw StateError('Confirm a current cleanup preview first');
    }
    _latest = null;
    _applying = true;
    try {
      return await _controller.run(
        cutoff,
        modules: modules,
        confirmedToken: preview.token,
      );
    } catch (error) {
      if (error.toString().contains('personal_date_cleanup_preview_changed')) {
        throw const PersonalDateCleanupPreviewChanged();
      }
      rethrow;
    } finally {
      _applying = false;
    }
  }
}
