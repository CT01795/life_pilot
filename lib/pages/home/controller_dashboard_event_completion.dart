import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/utils/logger.dart';

/// Coordinates the separate online writes without retrying ambiguous results.
final class ControllerDashboardEventCompletion {
  const ControllerDashboardEventCompletion();

  Future<ModelEventCompletionResult?> complete({
    required bool Function() isCurrent,
    required Future<CalendarCompletionStatus> Function() completeSchedule,
    required Future<bool> Function() cancelReminder,
    required List<
      ({Set<EventCompletionItem> items, Future<void> Function() save})
    >
    writes,
    bool Function(Set<EventCompletionItem>)? canWrite,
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
    final reminder = cancelCompletedReminder(
      cancelReminder,
      isCurrent: isCurrent,
    );
    bool? memoryInserted;
    final memory = saveMemoryIfAbsent == null
        ? null
        : _attempt(() async {
            memoryInserted = await saveMemoryIfAbsent();
          });
    // Null means nothing was submitted, unlike an unconfirmed response.
    final results = await Future.wait<bool?>([
      for (final write in writes)
        isCurrent() && canWrite?.call(write.items) != false
            ? _attempt(write.save)
            : Future<bool?>.value(),
    ]);
    final retryReminder = await reminder;
    final memoryConfirmed = await memory;
    if (!isCurrent()) return null;
    final saved = <EventCompletionItem>{};
    final unconfirmed = <EventCompletionItem>{};
    if (memoryConfirmed == false) unconfirmed.add(EventCompletionItem.memory);
    for (var i = 0; i < writes.length; i++) {
      if (results[i] case final confirmed?) {
        (confirmed ? saved : unconfirmed).addAll(writes[i].items);
      }
    }
    return ModelEventCompletionResult(
      memorySaved:
          memoryInserted == true || saved.contains(EventCompletionItem.memory),
      memoryAlreadyExists: memoryInserted == false,
      incomeSaved: saved.contains(EventCompletionItem.income),
      expenseSaved: saved.contains(EventCompletionItem.expense),
      pointsSaved: saved.contains(EventCompletionItem.points),
      retryReminder: retryReminder,
      linkedAccountChanged: results.contains(null),
      unconfirmed: Set.unmodifiable(unconfirmed),
    );
  }

  /// Only a failed cancellation produces a retry; the callback never rewrites records.
  static Future<Future<bool> Function()?> cancelCompletedReminder(
    Future<bool> Function() cancel, {
    required bool Function() isCurrent,
  }) async {
    var running = false;
    var cancelled = false;
    Future<bool> attempt() async {
      if (!isCurrent() || running) return false;
      if (cancelled) return true;
      running = true;
      try {
        cancelled = await cancel();
        return cancelled;
      } catch (error, stackTrace) {
        logger.w(
          'Could not cancel the completed schedule reminder',
          error: error,
          stackTrace: stackTrace,
        );
        return false;
      } finally {
        running = false;
      }
    }

    return await attempt() || !isCurrent() ? null : attempt;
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
