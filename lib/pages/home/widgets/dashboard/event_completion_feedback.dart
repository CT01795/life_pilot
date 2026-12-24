import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void showEventCompletionAccountsChanged(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        AppLocalizations.of(context)!.eventCompletionAccountsChanged,
      ),
    ),
  );
}

void showEventCompletionFeedback(
  BuildContext context,
  ModelEventCompletionResult result, {
  RouteViewScope? scope,
  void Function(EventCompletionItem)? onReview,
}) {
  final loc = AppLocalizations.of(context)!;
  final saved = [
    if (result.memorySaved) loc.eventMemory,
    if (result.incomeSaved) loc.eventIncome,
    if (result.expenseSaved) loc.eventExpense,
    if (result.pointsSaved) loc.pointsRecord,
  ];
  final completed =
      result.skippedStatus == CalendarCompletionStatus.alreadyCompleted
      ? loc.eventCompletionAlreadyDone
      : result.skippedStatus == CalendarCompletionStatus.notFound
      ? loc.eventCompletionNotFound
      : result.rolledBack
      ? loc.eventCompletionRolledBack
      : !result.scheduleSaved
      ? loc.eventCompletionNotConfirmed
      : saved.isEmpty
      ? loc.eventCompleted
      : loc.eventCompletedWithRecords(saved.join(' · '));
  final pending = result.unconfirmed;
  String label(EventCompletionItem item) => switch (item) {
    EventCompletionItem.memory => loc.eventMemory,
    EventCompletionItem.income => loc.eventIncome,
    EventCompletionItem.expense => loc.eventExpense,
    EventCompletionItem.points => loc.pointsRecord,
  };
  final pendingLabel = pending.isEmpty
      ? null
      : loc.eventCompletionUnconfirmed(pending.map(label).join(' · '));
  final retry = result.retryReminder;
  final hasReview = pendingLabel != null && onReview != null;
  bool current() => context.mounted && scope?.isCurrent() != false;

  // Each notification owns its own retry state. A late result must not hide
  // or redraw whichever notification the messenger happens to show next.
  var retrying = false;
  var reminderCancelled = false;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: StatefulBuilder(
        builder: (feedback, setState) {
          final reminderPending = retry != null && !reminderCancelled;
          final details = [
            if (result.memoryAlreadyExists) loc.eventCompletionMemoryKept,
            if (result.linkedAccountChanged) loc.eventCompletionAccountsChanged,
            ?pendingLabel,
            if (reminderPending) loc.calendarCompletionReminderNotUpdated,
            if (reminderCancelled) loc.cancelAlarm,
          ];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                completed,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              for (final detail in details)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(detail),
                ),
              if (reminderPending)
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(
                      feedback,
                    ).colorScheme.inversePrimary,
                  ),
                  onPressed: retrying || !current()
                      ? null
                      : () async {
                          if (!current() || retrying) return;
                          setState(() => retrying = true);
                          var cancelled = false;
                          try {
                            cancelled = await retry();
                          } catch (_) {
                            // Leave the same reminder retry available.
                          } finally {
                            if (feedback.mounted && current()) {
                              setState(() {
                                retrying = false;
                                reminderCancelled = cancelled;
                              });
                            }
                          }
                        },
                  child: Text(loc.eventCompletionRetryReminder),
                ),
            ],
          );
        },
      ),
      action: !hasReview
          ? null
          : SnackBarAction(
              label: loc.review,
              onPressed: () async {
                if (!context.mounted || scope?.isCurrent() == false) return;
                final item = await showProtectedDialog<EventCompletionItem>(
                  context: context,
                  scope: scope,
                  builder: (dialog) => SimpleDialog(
                    title: Text(pendingLabel),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: Text(loc.eventCompletionCheckBeforeAdding),
                      ),
                      for (final (item, title) in [
                        if (pending.contains(EventCompletionItem.memory))
                          (EventCompletionItem.memory, loc.memoryTrace),
                        if (pending.contains(EventCompletionItem.income) ||
                            pending.contains(EventCompletionItem.expense))
                          (EventCompletionItem.income, loc.accountRecords),
                        if (pending.contains(EventCompletionItem.points))
                          (EventCompletionItem.points, loc.pointsRecord),
                      ])
                        SimpleDialogOption(
                          onPressed: () => Navigator.pop(dialog, item),
                          child: Text(title),
                        ),
                    ],
                  ),
                );
                if (item != null &&
                    context.mounted &&
                    scope?.isCurrent() != false) {
                  onReview(item);
                }
              },
            ),
    ),
  );
}
