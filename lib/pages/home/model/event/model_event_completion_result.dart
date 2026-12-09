/// Which optional records were actually saved when a schedule was completed.
class ModelEventCompletionResult {
  const ModelEventCompletionResult({
    required this.memorySaved,
    required this.incomeSaved,
    required this.expenseSaved,
    required this.pointsSaved,
    this.scheduleSaved = true,
    this.rolledBack = false,
    this.unconfirmed = const {},
  });

  const ModelEventCompletionResult.notCompleted({bool rolledBack = false})
    : this(
        scheduleSaved: false,
        rolledBack: rolledBack,
        memorySaved: false,
        incomeSaved: false,
        expenseSaved: false,
        pointsSaved: false,
      );

  final bool scheduleSaved;
  final bool rolledBack;
  final bool memorySaved;
  final bool incomeSaved;
  final bool expenseSaved;
  final bool pointsSaved;

  /// An unsuccessful response may mean the write reached the server.
  final Set<EventCompletionItem> unconfirmed;
}

enum EventCompletionItem { memory, income, expense, points }
