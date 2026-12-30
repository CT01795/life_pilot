import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/event/service_event_tracking.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_event_completion_action.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

/// Connects the online home state and actions to the shared schedule view.
class OnlineTodayScheduleCard extends StatelessWidget {
  const OnlineTodayScheduleCard({
    super.key,
    required this.isExpanded,
    required this.onExpansionChanged,
    required this.showPoints,
  });

  final bool isExpanded, showPoints;
  final ValueChanged<bool> onExpansionChanged;

  @override
  Widget build(BuildContext context) {
    final scope = context.select((ModelAuthView auth) => auth.dataScope);
    final account = scope.account;
    final deviceOnly = scope.storage == DataStorageLocation.local;
    final dashboard = context.read<ControllerDashboard>();
    final tracking = deviceOnly ? null : context.read<EventTrackingService>();
    const section = DashboardSection.todaySchedule;
    final state = context.select(
      (ControllerDashboard controller) => (
        events: controller.state.todayEvents,
        hasSnapshot: controller.todayOverview.scheduleReady,
        loading: controller.isLoading(section),
        failed: controller.hasFailed(section),
        accountingId: controller.setting.accountingAccountId,
        accountingName: controller.setting.accountingAccountName,
        currency: controller.state.accountingCurrency,
        pointsId: controller.setting.pointAccountId,
        pointsName: controller.setting.pointAccountName,
        scope: controller.scopeRevision,
      ),
    );
    bool isCurrent() =>
        context.mounted &&
        dashboard.scopeRevision == state.scope &&
        context.read<ModelAuthView>().dataScope == scope;

    return TodayScheduleCard(
      key: ValueKey(state.scope),
      isExpanded: isExpanded,
      onExpansionChanged: onExpansionChanged,
      events: state.events,
      hasSnapshot: state.hasSnapshot,
      isLoading: state.loading,
      hasLoadFailed: state.failed,
      onRetry: () async {
        if (account == null || !isCurrent()) return;
        await dashboard.retrySection(section: section, account: account);
      },
      memoryAvailable: true,
      accountingAvailable: state.accountingId != null,
      pointsAvailable: showPoints && state.pointsId != null,
      onComplete: account == null
          ? null
          : (event) async {
              if (!isCurrent()) return;
              await completeDashboardEvent(
                context,
                event,
                account: account,
                accountingAccountId: state.accountingId,
                accountingAccountName: state.accountingName,
                accountingCurrency: state.currency,
                pointAccountId: state.pointsId,
                pointAccountName: state.pointsName,
                showPoints: showPoints,
              );
            },
      onOpenCalendar: () =>
          context.read<ControllerPageMain>().changePage(PageType.personalEvent),
      referenceActions: (event) => tracking == null
          ? WidgetsOfflineEventReference.schedule(
              city: event.city,
              location: event.location,
              url: event.masterUrl,
              isCurrent: isCurrent,
            )
          : _references(context, event, tracking, isCurrent),
    );
  }

  Widget _references(
    BuildContext context,
    CalendarEvent event,
    EventTrackingService tracking,
    bool Function() isCurrent,
  ) {
    final address = eventReferenceAddress(event.city, event.location);
    final link = event.masterUrl?.trim() ?? '';
    Future<void> open(Future<bool> Function() action) async {
      if (!isCurrent()) return;
      if (!await action() && isCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.externalLinkOpenFailed),
          ),
        );
      }
    }

    return WidgetsEventReferenceActions(
      onAddress: address.isEmpty
          ? null
          : () => open(
              () => tracking.openEventMap(
                eventId: event.id,
                eventName: event.name,
                city: event.city,
                location: event.location,
              ),
            ),
      onLink: link.isEmpty
          ? null
          : () => open(
              () => tracking.openEventLink(
                eventId: event.id,
                eventName: event.name,
                url: link,
              ),
            ),
    );
  }
}
