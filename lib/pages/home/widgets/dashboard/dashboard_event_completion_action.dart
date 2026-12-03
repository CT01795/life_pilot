import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/accounting/service_ledger_entry_defaults.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/pages/home/service/calendar_service.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_sheet.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_accounting.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/utils/logger.dart';

/// Presents the common completion form; controllers and services own writes.
Future<void> completeDashboardEvent(
  BuildContext context,
  CalendarEvent e, {
  required String? account,
  required String? accountingAccountId,
  required String? accountingAccountName,
  required String accountingCurrency,
  required String? pointAccountId,
  required String? pointAccountName,
  required bool showPoints,
}) async {
  if (account == null || account.isEmpty) return;
  final loc = AppLocalizations.of(context)!;
  final auth = context.read<ControllerAuth>();
  final scope = (
    auth.currentAccount,
    auth.preferredStorage,
    auth.personalDataRevision,
  );
  bool isCurrent() =>
      context.mounted &&
      scope ==
          (
            auth.currentAccount,
            auth.preferredStorage,
            auth.personalDataRevision,
          );
  (bool, String)? accountingDefault;
  (bool, String)? pointDefault;
  try {
    final defaults = await ServiceLedgerEntryDefaults().load(
      expectedEmail: account,
      accountingAccountId: accountingAccountId,
      pointAccountId: showPoints ? pointAccountId : null,
    );
    accountingDefault = defaults.accounting;
    pointDefault = defaults.points;
  } catch (error, stackTrace) {
    logger.w(
      'Could not load latest record defaults.',
      error: error,
      stackTrace: stackTrace,
    );
  }
  if (!isCurrent()) return;
  final choice = await showEventCompletionSheet(
    context,
    eventName: e.name,
    accountingAccountName: accountingAccountName,
    accountingCurrency: accountingCurrency,
    pointAccountName: pointAccountName,
    allowPoints: showPoints,
    initialAccountingIsIncome: accountingDefault?.$1 ?? false,
    initialAccountingCategory:
        accountingDefault?.$2 ?? RecordCategories.uncategorized,
    initialPointsArePositive: pointDefault?.$1 ?? true,
    initialPointCategory: pointDefault?.$2 ?? RecordCategories.uncategorized,
  );
  if (choice == null || !isCurrent() || !context.mounted) {
    return;
  }
  final notifications = context.read<ControllerNotification>();
  try {
    await context.read<ControllerDashboard>().completeEvent(
      id: e.id,
      account: account,
    );
    await notifications.cancelAllEventReminders(eventId: e.id);
  } catch (error, stackTrace) {
    logger.e(
      'Could not complete today schedule event.',
      error: error,
      stackTrace: stackTrace,
    );
    if (context.mounted) {
      final message = subscriptionErrorMessage(loc, error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message.isNotEmpty ? message : loc.eventSaveFailed),
        ),
      );
    }
    return;
  }
  if (!isCurrent() || !context.mounted) return;
  final pendingWrites = <Future<void>>[];
  var memorySaved = false;
  var accountingSaved = false;
  var pointsSaved = false;
  if (choice.addToMemory) {
    final calendar = context.read<CalendarService>();
    pendingWrites.add(() async {
      try {
        final event = await context
            .read<ControllerDashboard>()
            .loadCalendarEventDetail(summary: e, account: account);
        if (!isCurrent()) return;
        await calendar.addCalendarEventToMemory(
          account: account,
          event: event,
          id: e.id,
          selectedDate: DateTime.now(),
        );
        memorySaved = true;
      } catch (error, stackTrace) {
        logger.e(
          'Could not add calendar event to memory.',
          error: error,
          stackTrace: stackTrace,
        );
        if (context.mounted) {
          final message = subscriptionErrorMessage(loc, error);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.isNotEmpty ? message : loc.eventSaveFailed),
            ),
          );
        }
      }
    }());
  }
  final accountingRecords = buildEventAccountingRecords(
    eventName: e.name,
    eventId: e.id,
    currency: accountingCurrency,
    recordedAt: choice.recordedAt,
    incomeValue: choice.incomeValue,
    incomeCategory: choice.incomeCategory,
    expenseValue: choice.expenseValue,
    expenseCategory: choice.expenseCategory,
  );
  if (accountingRecords.isNotEmpty) {
    pendingWrites.add(() async {
      try {
        await ServiceAccounting().insertRecordsBatch(
          accountId: accountingAccountId!,
          type: 'balance',
          records: accountingRecords,
          currency: accountingCurrency,
        );
        accountingSaved = true;
      } catch (error, stackTrace) {
        logger.e(
          'Could not add event accounting records.',
          error: error,
          stackTrace: stackTrace,
        );
        if (context.mounted) {
          final message = subscriptionErrorMessage(loc, error);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.isNotEmpty ? message : loc.eventSaveFailed),
            ),
          );
        }
      }
    }());
  }
  if (choice.pointValue case final value?) {
    pendingWrites.add(() async {
      try {
        await ServicePointRecord().insertRecordsBatch(
          accountId: pointAccountId!,
          type: 'points',
          records: [
            PointRecordPreview(
              description: e.name,
              value: value,
              eventId: e.id,
              date: choice.recordedAt,
              primaryCategory: choice.pointCategory,
            ),
          ],
        );
        pointsSaved = true;
      } catch (error, stackTrace) {
        logger.e(
          'Could not add event point record.',
          error: error,
          stackTrace: stackTrace,
        );
        if (context.mounted) {
          final message = subscriptionErrorMessage(loc, error);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.isNotEmpty ? message : loc.eventSaveFailed),
            ),
          );
        }
      }
    }());
  }
  await Future.wait(pendingWrites);
  if (!isCurrent() || !context.mounted) {
    return;
  }
  if (pendingWrites.isEmpty) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(loc.eventCompleted)));
    return;
  }
  final refreshes = <Future<void>>[
    context.read<ControllerAuth>().refreshSubscriptionUsage(),
    if (accountingRecords.isNotEmpty)
      context.read<ControllerDashboard>().refreshAccounting(
        accountId: accountingAccountId!,
      ),
    if (choice.pointValue != null)
      context.read<ControllerDashboard>().refreshPoints(
        accountId: pointAccountId!,
      ),
  ];
  await Future.wait(refreshes);
  if (!context.mounted) {
    return;
  }
  final savedItems = <String>[
    if (memorySaved) loc.eventMemory,
    if (accountingSaved && choice.incomeValue != null) loc.eventIncome,
    if (accountingSaved && choice.expenseValue != null) loc.eventExpense,
    if (pointsSaved) loc.pointsRecord,
  ];
  final message = savedItems.isEmpty
      ? loc.eventCompleted
      : loc.eventCompletedWithRecords(savedItems.join(' · '));
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
