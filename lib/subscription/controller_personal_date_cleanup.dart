import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';

final class ControllerPersonalDateCleanup {
  ControllerPersonalDateCleanup(ControllerAuth auth, this.repository)
    : _auth = auth,
      _access = null,
      _profile = null,
      account = auth.currentAccount,
      storage = auth.preferredStorage,
      revision = auth.personalDataRevision;

  ControllerPersonalDateCleanup.offline(
    ControllerOfflineAccess access,
    OfflineProfile profile,
    this.repository,
  ) : _auth = null,
      _access = access,
      _profile = profile,
      account = profile.account,
      storage = DataStorageLocation.local,
      revision = 0;

  final ControllerAuth? _auth;
  final ControllerOfflineAccess? _access;
  final OfflineProfile? _profile;
  final RepositoryPersonalDateCleanup repository;
  final String? account;
  final DataStorageLocation storage;
  final int revision;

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
      return repository.runOffline(
        profile: profile,
        cutoff: cutoff,
        modules: selected,
        ensureCurrent: guard,
        confirmedToken: confirmedToken,
      );
    }
    return repository.run(
      owner: account!,
      storage: storage,
      cutoff: cutoff,
      modules: selected,
      ensureCurrent: guard,
      confirmedToken: confirmedToken,
    );
  }
}
