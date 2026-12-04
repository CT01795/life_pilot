import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';

void showEventCompletionFeedback(
  BuildContext context,
  ModelEventCompletionResult result,
) {
  final loc = AppLocalizations.of(context)!;
  final saved = [
    if (result.memorySaved) loc.eventMemory,
    if (result.incomeSaved) loc.eventIncome,
    if (result.expenseSaved) loc.eventExpense,
    if (result.pointsSaved) loc.pointsRecord,
  ];
  final message = saved.isEmpty
      ? loc.eventCompleted
      : loc.eventCompletedWithRecords(saved.join(' · '));
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
