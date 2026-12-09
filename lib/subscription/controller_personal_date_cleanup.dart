import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';

final class ControllerPersonalDateCleanup {
  ControllerPersonalDateCleanup(this.auth, this.repository)
    : account = auth.currentAccount,
      storage = auth.preferredStorage,
      revision = auth.personalDataRevision;

  final ControllerAuth auth;
  final RepositoryPersonalDateCleanup repository;
  final String? account;
  final DataStorageLocation storage;
  final int revision;

  bool get sameAccountAndStorage =>
      !auth.notifierDisposed &&
      !auth.isAnonymous &&
      account != null &&
      account!.isNotEmpty &&
      auth.currentAccount == account &&
      auth.preferredStorage == storage;

  bool get isCurrent =>
      sameAccountAndStorage &&
      !auth.accountVerificationBlocked &&
      auth.personalDataRevision == revision;

  Future<PersonalDateCleanupPreview> run(
    DateTime cutoff, {
    required Set<PersonalCleanupModule> modules,
    String? confirmedToken,
  }) async {
    void guard() {
      if (!isCurrent) throw StateError('Personal cleanup scope changed');
    }

    guard();
    return repository.run(
      owner: account!,
      storage: storage,
      cutoff: cutoff,
      modules: modules,
      ensureCurrent: guard,
      confirmedToken: confirmedToken,
    );
  }
}
