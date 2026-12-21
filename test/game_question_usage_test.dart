import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_subscription_usage.dart';

class _Auth extends ControllerAuth {
  @override
  DataStorageLocation preferredStorage = DataStorageLocation.local;

  @override
  bool get isSysAdmin => false;

  @override
  SubscriptionSnapshot subscription = const SubscriptionSnapshot(
    plan: 'test',
    usage: {
      'game_questions': SubscriptionUsage(
        resource: 'game_questions',
        used: 7,
        quota: 10,
      ),
    },
  );
}

void main() {
  test('question usage only displays a snapshot for the current storage', () {
    final auth = _Auth();
    addTearDown(auth.dispose);
    GameQuestionUsage state({bool pin = false}) =>
        ControllerGameQuestionUsage.resolve(auth, pinOffline: pin);
    expect(state().mode, GameQuestionUsageMode.hidden);
    auth.subscription = const SubscriptionSnapshot(
      plan: 'test',
      storagePlan: 'local',
      usage: {
        'game_questions': SubscriptionUsage(
          resource: 'game_questions',
          used: 3,
          quota: -1,
        ),
      },
    );
    expect(state().mode, GameQuestionUsageMode.device);
    expect(state().usage?.used, 3);
    expect(state(pin: true).mode, GameQuestionUsageMode.hidden);
    auth.preferredStorage = DataStorageLocation.cloud;
    expect(state().mode, GameQuestionUsageMode.hidden);
    auth.subscription = const SubscriptionSnapshot(
      plan: 'test',
      usage: {
        'game_questions': SubscriptionUsage(
          resource: 'game_questions',
          used: 7,
          quota: 10,
        ),
      },
    );
    expect(state().mode, GameQuestionUsageMode.cloud);
  });
}
