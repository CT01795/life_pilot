/// Which optional records were actually saved when a schedule was completed.
class ModelEventCompletionResult {
  const ModelEventCompletionResult({
    required this.memorySaved,
    required this.incomeSaved,
    required this.expenseSaved,
    required this.pointsSaved,
  });

  final bool memorySaved;
  final bool incomeSaved;
  final bool expenseSaved;
  final bool pointsSaved;
}
