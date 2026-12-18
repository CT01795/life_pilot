import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_feedback.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/accounting/service_ledger_entry_defaults.dart';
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
  final auth = context.read<ControllerAuth>();
  final dashboard = context.read<ControllerDashboard>();
  final routeScope = capturePersonalDataRouteScope(auth);
  bool isCurrent() =>
      context.mounted &&
      auth.currentAccount == account &&
      routeScope.isCurrent() &&
      !dashboard.notifierDisposed;
  bool Function() captureTarget({required bool points, required String? id}) {
    String? selectedId() => points
        ? dashboard.setting.pointAccountId
        : dashboard.setting.accountingAccountId;
    return ControllerHomeQuickEntry.captureSelection(
      readSelection: () => (
        selectedId(),
        dashboard.quickEntry.selectionRevision(points: points),
      ),
      isSessionCurrent: () =>
          isCurrent() &&
          !dashboard.quickEntry.switchingLedger(points: points) &&
          selectedId() == id,
    );
  }

  final accountingCurrent = captureTarget(
    points: false,
    id: accountingAccountId,
  );
  final pointsCurrent = showPoints
      ? captureTarget(points: true, id: pointAccountId)
      : isCurrent;
  bool targetsCurrent() => accountingCurrent() && pointsCurrent();
  bool checkTargets() {
    if (!isCurrent()) return false;
    if (targetsCurrent()) return true;
    showEventCompletionAccountsChanged(context);
    return false;
  }

  if (!checkTargets()) return;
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
  if (!checkTargets()) return;
  final choice = await showEventCompletionSheet(
    context,
    eventName: e.name,
    accountingAccountName: accountingAccountName,
    accountingCurrency: accountingCurrency,
    pointAccountName: pointAccountName,
    allowPoints: showPoints,
    scope: (
      changes: Listenable.merge([routeScope.changes, dashboard]),
      isCurrent: targetsCurrent,
    ),
    initialAccountingIsIncome: accountingDefault?.$1 ?? false,
    initialAccountingCategory:
        accountingDefault?.$2 ?? RecordCategories.uncategorized,
    initialPointsArePositive: pointDefault?.$1 ?? true,
    initialPointCategory: pointDefault?.$2 ?? RecordCategories.uncategorized,
  );
  if (!checkTargets() || choice == null || !context.mounted) {
    return;
  }
  final notifications = context.read<ControllerNotification?>();
  final calendarView = context.read<ControllerCalendar?>();
  final isCalendarCurrent = calendarView?.captureCalendarMemoryScope();
  final calendar = choice.addToMemory ? context.read<CalendarService>() : null;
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
  final result = await const ControllerDashboardEventCompletion().complete(
    isCurrent: isCurrent,
    canWrite: (items) => items.contains(EventCompletionItem.points)
        ? pointsCurrent()
        : accountingCurrent(),
    completeSchedule: () => dashboard.completeEvent(
      id: e.id,
      account: account,
      onConfirmed: () {
        if (routeScope.isCurrent() && isCalendarCurrent?.call() == true) {
          calendarView?.publishCompletedEvent(
            e.id,
            start: e.startDate,
            end: e.endDate,
          );
        }
      },
    ),
    cancelReminder: () async {
      if (notifications == null) return true;
      await notifications.initialize();
      if (!isCurrent()) return false;
      return (await notifications.cancelAllEventReminders(
        eventId: e.id,
      )).success;
    },
    saveMemoryIfAbsent: calendar == null
        ? null
        : () async {
            final event = await dashboard.loadCalendarEventDetail(
              summary: e,
              account: account,
            );
            return calendar.addCalendarEventToMemory(
              account: account,
              event: event,
              selectedDate: choice.recordedAt,
              isCurrent: isCurrent,
            );
          },
    writes: [
      if (accountingRecords.isNotEmpty)
        (
          items: {
            if (choice.incomeValue != null) EventCompletionItem.income,
            if (choice.expenseValue != null) EventCompletionItem.expense,
          },
          save: () => ServiceAccounting().insertRecordsBatch(
            accountId: accountingAccountId!,
            type: 'balance',
            records: accountingRecords,
            currency: accountingCurrency,
          ),
        ),
      if (choice.pointValue case final value?)
        (
          items: {EventCompletionItem.points},
          save: () => ServicePointRecord().insertRecordsBatch(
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
          ),
        ),
    ],
  );
  if (!isCurrent() || result == null) return;
  final navigation = context.read<ControllerPageMain?>();
  showEventCompletionFeedback(
    context,
    result,
    scope: routeScope,
    onReview: navigation == null
        ? null
        : (item) {
            if (!isCurrent() || navigation.notifierDisposed) return;
            navigation.changePage(switch (item) {
              EventCompletionItem.memory => PageType.memoryTrace,
              EventCompletionItem.income ||
              EventCompletionItem.expense => PageType.accountRecords,
              EventCompletionItem.points => PageType.pointsRecord,
            });
          },
  );
  if (result.memorySaved ||
      result.incomeSaved ||
      result.expenseSaved ||
      result.pointsSaved) {
    try {
      await Future.wait<void>([
        auth.refreshSubscriptionUsage(),
        if (result.incomeSaved || result.expenseSaved)
          dashboard.refreshAccounting(accountId: accountingAccountId!),
        if (result.pointsSaved)
          dashboard.refreshPoints(accountId: pointAccountId!),
      ]);
    } catch (error, stackTrace) {
      logger.w(
        'Could not refresh after schedule completion',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
