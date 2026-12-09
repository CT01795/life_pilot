import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/utils/logger.dart';

typedef DashboardCompletionWrite = ({
  Set<EventCompletionItem> items,
  Future<void> Function() save,
});

/// Coordinates the separate online writes without retrying ambiguous results.
final class ControllerDashboardEventCompletion {
  const ControllerDashboardEventCompletion();

  Future<ModelEventCompletionResult?> complete({
    required bool Function() isCurrent,
    required Future<void> Function() completeSchedule,
    required Future<void> Function() cancelReminder,
    required List<DashboardCompletionWrite> writes,
  }) async {
    if (!isCurrent()) return null;
    try {
      await completeSchedule();
    } catch (error, stackTrace) {
      logger.e(
        'Schedule completion was not confirmed',
        error: error,
        stackTrace: stackTrace,
      );
      return isCurrent()
          ? const ModelEventCompletionResult.notCompleted()
          : null;
    }
    if (!isCurrent()) return null;
    final reminder = _attempt(cancelReminder);
    final results = await Future.wait([
      for (final write in writes)
        isCurrent() ? _attempt(write.save) : Future.value(false),
    ]);
    await reminder;
    if (!isCurrent()) return null;
    final saved = <EventCompletionItem>{};
    final unconfirmed = <EventCompletionItem>{};
    for (var i = 0; i < writes.length; i++) {
      (results[i] ? saved : unconfirmed).addAll(writes[i].items);
    }
    return ModelEventCompletionResult(
      memorySaved: saved.contains(EventCompletionItem.memory),
      incomeSaved: saved.contains(EventCompletionItem.income),
      expenseSaved: saved.contains(EventCompletionItem.expense),
      pointsSaved: saved.contains(EventCompletionItem.points),
      unconfirmed: Set.unmodifiable(unconfirmed),
    );
  }

  Future<bool> _attempt(Future<void> Function() write) async {
    try {
      await write();
      return true;
    } catch (error, stackTrace) {
      logger.w(
        'Schedule follow-up failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
