import 'package:life_pilot/calendar/model_calendar_completion_status.dart';

/// Which optional records were actually saved when a schedule was completed.
class ModelEventCompletionResult {
  const ModelEventCompletionResult({
    required this.memorySaved,
    this.memoryAlreadyExists = false,
    required this.incomeSaved,
    required this.expenseSaved,
    required this.pointsSaved,
    this.scheduleSaved = true,
    this.rolledBack = false,
    this.skippedStatus,
    this.retryReminder,
    this.linkedAccountChanged = false,
    this.unconfirmed = const {},
  });

  const ModelEventCompletionResult.notCompleted({
    bool rolledBack = false,
    CalendarCompletionStatus? skippedStatus,
  }) : this(
         scheduleSaved: false,
         rolledBack: rolledBack,
         skippedStatus: skippedStatus,
         memorySaved: false,
         incomeSaved: false,
         expenseSaved: false,
         pointsSaved: false,
       );

  final bool scheduleSaved;
  final bool rolledBack;
  final CalendarCompletionStatus? skippedStatus;
  final Future<bool> Function()? retryReminder;
  final bool linkedAccountChanged;
  final bool memorySaved;
  final bool memoryAlreadyExists;
  final bool incomeSaved;
  final bool expenseSaved;
  final bool pointsSaved;

  /// An unsuccessful response may mean the write reached the server.
  final Set<EventCompletionItem> unconfirmed;

  ModelEventCompletionResult withReminderRetry(Future<bool> Function() retry) =>
      ModelEventCompletionResult(
        scheduleSaved: scheduleSaved,
        rolledBack: rolledBack,
        skippedStatus: skippedStatus,
        retryReminder: retry,
        linkedAccountChanged: linkedAccountChanged,
        memorySaved: memorySaved,
        memoryAlreadyExists: memoryAlreadyExists,
        incomeSaved: incomeSaved,
        expenseSaved: expenseSaved,
        pointsSaved: pointsSaved,
        unconfirmed: unconfirmed,
      );
}

enum EventCompletionItem { memory, income, expense, points }
