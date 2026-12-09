import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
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
    required Future<CalendarCompletionStatus> Function() completeSchedule,
    required Future<bool> Function() cancelReminder,
    required List<DashboardCompletionWrite> writes,
    Future<bool> Function()? saveMemoryIfAbsent,
  }) async {
    if (!isCurrent()) return null;
    try {
      final status = await completeSchedule();
      if (!isCurrent()) return null;
      if (status != CalendarCompletionStatus.completedNow) {
        return ModelEventCompletionResult.notCompleted(skippedStatus: status);
      }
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
    final reminder = cancelCompletedReminder(cancelReminder);
    bool? memoryInserted;
    final memory = saveMemoryIfAbsent == null
        ? null
        : _attempt(() async {
            memoryInserted = await saveMemoryIfAbsent();
          });
    final results = await Future.wait([
      for (final write in writes)
        isCurrent() ? _attempt(write.save) : Future.value(false),
    ]);
    final reminderUpdated = await reminder;
    final memoryConfirmed = await memory;
    if (!isCurrent()) return null;
    final saved = <EventCompletionItem>{};
    final unconfirmed = <EventCompletionItem>{};
    if (memoryConfirmed == false) unconfirmed.add(EventCompletionItem.memory);
    for (var i = 0; i < writes.length; i++) {
      (results[i] ? saved : unconfirmed).addAll(writes[i].items);
    }
    return ModelEventCompletionResult(
      memorySaved:
          memoryInserted == true || saved.contains(EventCompletionItem.memory),
      memoryAlreadyExists: memoryInserted == false,
      incomeSaved: saved.contains(EventCompletionItem.income),
      expenseSaved: saved.contains(EventCompletionItem.expense),
      pointsSaved: saved.contains(EventCompletionItem.points),
      reminderUpdateFailed: !reminderUpdated,
      unconfirmed: Set.unmodifiable(unconfirmed),
    );
  }

  static Future<bool> cancelCompletedReminder(
    Future<bool> Function() cancel,
  ) async {
    try {
      return await cancel();
    } catch (error, stackTrace) {
      logger.w(
        'Could not cancel the completed schedule reminder',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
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
