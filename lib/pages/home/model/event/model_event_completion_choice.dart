import 'package:life_pilot/utils/record_categories.dart';

/// The optional records confirmed alongside completing the schedule.
class EventCompletionChoice {
  const EventCompletionChoice({
    required this.addToMemory,
    this.incomeValue,
    this.incomeCategory = RecordCategories.uncategorized,
    this.expenseValue,
    this.expenseCategory = RecordCategories.uncategorized,
    this.pointValue,
    this.pointCategory = RecordCategories.uncategorized,
    required this.recordedAt,
  });

  final bool addToMemory;
  final num? incomeValue;
  final String incomeCategory;
  final num? expenseValue;
  final String expenseCategory;
  final int? pointValue;
  final String pointCategory;
  final DateTime recordedAt;
}
