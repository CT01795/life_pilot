import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/subscription/model_subscription_usage.dart';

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
