import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_subscription_usage.dart';

class _Auth extends ControllerAuth {
  int reads = 0;
  bool failRead = false;

  @override
  Future<void> refreshSubscriptionResource(
    String resource, {
    bool reportFailure = false,
  }) async {
    expect(resource, 'game_questions');
    expect(reportFailure, true);
    reads++;
    if (failRead) throw StateError('Usage unavailable');
  }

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

class _PinQuestionService extends ServiceGame {
  @override
  bool get isOfflineQuestionManagement => true;
}

void main() {
  test(
    'usage failure has an independent read retry and PIN skips it',
    () async {
      final auth = _Auth()..failRead = true;
      final refresh = ControllerGameQuestionUsageRefresh();
      addTearDown(auth.dispose);
      addTearDown(refresh.dispose);
      refresh.afterDeletion(auth, _PinQuestionService(), isCurrent: () => true);
      expect(auth.reads, 0);
      refresh.afterDeletion(auth, null, isCurrent: () => true);
      await Future<void>.delayed(Duration.zero);
      expect(refresh.failed, true);
      auth.failRead = false;
      await refresh.retry();
      expect(auth.reads, 2);
      expect(refresh.failed, false);
      auth.preferredStorage = DataStorageLocation.cloud;
      await refresh.retry();
      expect(auth.reads, 2);
    },
  );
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
