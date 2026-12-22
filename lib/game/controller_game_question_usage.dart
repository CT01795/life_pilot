import 'dart:async';

import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/subscription/model_subscription_usage.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

enum GameQuestionUsageMode { hidden, device, cloud }

typedef GameQuestionUsage = ({
  GameQuestionUsageMode mode,
  SubscriptionUsage? usage,
});

abstract final class ControllerGameQuestionUsage {
  static const resource = 'game_questions';

  static GameQuestionUsage resolve(
    ControllerAuth? auth, {
    required bool pinOffline,
  }) {
    if (pinOffline || auth == null) {
      return (mode: GameQuestionUsageMode.hidden, usage: null);
    }
    final local = auth.preferredStorage == DataStorageLocation.local;
    final snapshot = auth.subscription;
    final usage = snapshot[resource];
    if (usage == null ||
        snapshot.storagePlan != auth.preferredStorage.name ||
        (!local && auth.isSysAdmin)) {
      return (mode: GameQuestionUsageMode.hidden, usage: null);
    }
    return (
      mode: local ? GameQuestionUsageMode.device : GameQuestionUsageMode.cloud,
      usage: usage,
    );
  }

  static Future<void> refresh(
    ControllerAuth? auth,
    ServiceGame? service,
  ) async {
    if (auth == null || service?.isOfflineQuestionManagement == true) return;
    await auth.refreshSubscriptionResource(resource);
  }
}

/// Usage is a separate read after a committed delete, never part of the write.
class ControllerGameQuestionUsageRefresh extends SafeChangeNotifier {
  Future<void> Function()? _read;
  bool Function()? _isCurrent;
  int _revision = 0;
  bool _failed = false;

  bool get failed => _failed && _isCurrent?.call() == true;

  void afterDeletion(
    ControllerAuth? auth,
    ServiceGame? service, {
    required bool Function() isCurrent,
  }) {
    if (notifierDisposed ||
        auth == null ||
        service?.isOfflineQuestionManagement == true ||
        !isCurrent()) {
      return;
    }
    currentScope() => (
      auth.currentAccount,
      auth.preferredStorage,
      auth.personalDataRevision,
      auth.isLoggedIn,
    );
    final scope = currentScope();
    _isCurrent = () =>
        !auth.notifierDisposed && currentScope() == scope && isCurrent();
    _read = () => auth.refreshSubscriptionResource(
      ControllerGameQuestionUsage.resource,
      reportFailure: true,
    );
    unawaited(retry());
  }

  Future<void> retry() async {
    final read = _read;
    if (read == null || notifierDisposed || _isCurrent?.call() != true) return;
    final revision = ++_revision;
    _failed = false;
    notifyListeners();
    bool current() =>
        !notifierDisposed &&
        revision == _revision &&
        _isCurrent?.call() == true;
    try {
      if (current()) await read();
    } catch (_) {
      if (current()) {
        _failed = true;
        notifyListeners();
      }
    }
  }
}
