import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_schedule_query.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/event/service_event_tracking.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/async_action_checkbox.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_event_completion_action.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_section_loading.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_card_header.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_header_summary.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:provider/provider.dart';

class TodayScheduleCard extends StatelessWidget {
  final bool isExpanded;
  final ValueChanged<bool> onExpansionChanged;
  final bool showPoints;
  final List<CalendarEvent>? offlineEvents;
  final Future<void> Function(CalendarEvent)? onOfflineComplete;
  final VoidCallback? onOpenOfflineCalendar;
  final bool offlineAccountingAvailable, offlinePointsAvailable;
  final bool offlineMemoryAvailable;

  const TodayScheduleCard({
    super.key,
    required this.isExpanded,
    required this.onExpansionChanged,
    this.showPoints = true,
    this.offlineEvents,
    this.onOfflineComplete,
    this.onOpenOfflineCalendar,
    this.offlineAccountingAvailable = false,
    this.offlinePointsAvailable = false,
    this.offlineMemoryAvailable = true,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final offline = offlineEvents != null;
    final account = offline
        ? null
        : context.select<ModelAuthView, String?>((auth) => auth.account);
    final tracking = offline ? null : context.read<EventTrackingService>();
    final events =
        offlineEvents ??
        context.select<ControllerDashboard, List<CalendarEvent>>(
          (m) => m.state.todayEvents,
        );
    final schedule = ModelDashboardScheduleQuery(now);
    final review = events.where(schedule.isReviewEvent).toList(growable: false);
    final upcoming = events
        .where((event) => !schedule.isReviewEvent(event))
        .toList(growable: false);
    final rows = [...review.reversed, ...upcoming.take(5)];
    final firstReview = review.lastOrNull;
    final firstUpcoming = upcoming.firstOrNull;
    final hasLoadFailed =
        !offline &&
        context.select<ControllerDashboard, bool>(
          (m) => m.hasFailed(DashboardSection.todaySchedule),
        );
    final isLoading =
        !offline &&
        context.select<ControllerDashboard, bool>(
          (m) => m.isLoading(DashboardSection.todaySchedule),
        );
    final accountingAccountId = offline
        ? null
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.accountingAccountId,
          );
    final accountingAccountName = offline
        ? null
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.accountingAccountName,
          );
    final accountingCurrency = offline
        ? ''
        : context.select<ControllerDashboard, String>(
            (m) => m.state.accountingCurrency,
          );
    final pointAccountId = offline
        ? null
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.pointAccountId,
          );
    final pointAccountName = offline
        ? null
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.pointAccountName,
          );

    return Card(
      color: colorScheme.brightness == Brightness.dark
          ? colorScheme.surfaceContainerHigh
          : const Color(0xFFD6E4F0),
      child: Padding(
        padding: Insets.all12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardCardHeader(
              icon: Icons.calendar_today,
              title: loc.upcomingSchedule,
              trailingWidth: null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!isExpanded)
                    DashboardHeaderSummary(
                      value: events.length.toString(),
                      tooltip: loc.upcomingSchedule,
                      isLoading: isLoading && events.isEmpty,
                    ),
                  IconButton(
                    tooltip: isExpanded
                        ? loc.collapseSection
                        : loc.expandSection,
                    onPressed: () => onExpansionChanged(!isExpanded),
                    icon: AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(Icons.keyboard_arrow_down),
                    ),
                  ),
                ],
              ),
            ),
            if (isExpanded) ...[
              if (events.any((event) => !event.isShared) &&
                  (!offline ||
                      (onOfflineComplete != null &&
                          (offlineMemoryAvailable ||
                              offlineAccountingAvailable ||
                              (showPoints && offlinePointsAvailable))))) ...[
                Gaps.h8,
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.homeJourneyReviewHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Gaps.h8,
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (!offline || offlineMemoryAvailable)
                            _JourneyStep(
                              icon: Icons.auto_stories_outlined,
                              label: loc.eventMemory,
                            ),
                          if (offline
                              ? offlineAccountingAvailable
                              : accountingAccountId != null)
                            _JourneyStep(
                              icon: Icons.account_balance_wallet_outlined,
                              label: loc.accountRecords,
                            ),
                          if (showPoints &&
                              (offline
                                  ? offlinePointsAvailable
                                  : pointAccountId != null))
                            _JourneyStep(
                              icon: Icons.stars_outlined,
                              label: loc.pointsRecord,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              Gaps.h16,
              if (isLoading && events.isNotEmpty)
                const LinearProgressIndicator(),
              if (hasLoadFailed)
                DashboardLoadFailure(
                  onRetry: () =>
                      context.read<ControllerDashboard>().retrySection(
                        section: DashboardSection.todaySchedule,
                        account: account!,
                      ),
                )
              else if (isLoading && events.isEmpty)
                const DashboardSectionLoading()
              else if (events.isEmpty)
                ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text(loc.noInfoAvailable),
                )
              else
                for (final e in rows) ...[
                  if (identical(e, firstReview))
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(loc.homeUnfinishedPastSchedules),
                    ),
                  if (review.isNotEmpty && identical(e, firstUpcoming))
                    const Divider(),
                  RepaintBoundary(
                    key: ValueKey(e.id),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: e.isShared
                          ? Tooltip(
                              message: loc.calendarSharedReadOnly,
                              child: const Icon(Icons.visibility_outlined),
                            )
                          : Tooltip(
                              message: loc.completeEventTitle,
                              child: SizedBox.square(
                                dimension: 48,
                                child: AsyncActionCheckbox(
                                  onAccepted: () async {
                                    if (offline) {
                                      await onOfflineComplete?.call(e);
                                      return;
                                    }
                                    await completeDashboardEvent(
                                      context,
                                      e,
                                      account: account,
                                      accountingAccountId: accountingAccountId,
                                      accountingAccountName:
                                          accountingAccountName,
                                      accountingCurrency: accountingCurrency,
                                      pointAccountId: pointAccountId,
                                      pointAccountName: pointAccountName,
                                      showPoints: showPoints,
                                    );
                                  },
                                ),
                              ),
                            ),
                      title: Tooltip(
                        message: !offline && e.masterUrl?.isNotEmpty == true
                            ? loc.clickHereToSeeMore
                            : '',
                        child: InkWell(
                          onTap:
                              (tracking == null ||
                                  e.masterUrl == null ||
                                  e.masterUrl!.isEmpty)
                              ? null
                              : () async {
                                  if (!await tracking.openEventLink(
                                        eventId: e.id,
                                        eventName: e.name,
                                        url: e.masterUrl,
                                      ) &&
                                      context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          loc.externalLinkOpenFailed,
                                        ),
                                      ),
                                    );
                                  }
                                },
                          child: Text(
                            e.isShared
                                ? '${_scheduleListTitle(loc, e, now)} · ${loc.calendarSharedReadOnly}'
                                : _scheduleListTitle(loc, e, now),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  (offline ||
                                      e.masterUrl == null ||
                                      e.masterUrl!.isEmpty)
                                  ? colorScheme.onSurface
                                  : colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      subtitle: Tooltip(
                        message:
                            (!offline &&
                                ((e.city != null && e.city!.isNotEmpty) ||
                                    (e.location != null &&
                                        e.location!.isNotEmpty)))
                            ? loc.openMap
                            : '',
                        child: InkWell(
                          onTap:
                              tracking != null &&
                                  ((e.city != null && e.city!.isNotEmpty) ||
                                      (e.location != null &&
                                          e.location!.isNotEmpty))
                              ? () async {
                                  if (!await tracking.openEventMap(
                                        eventId: e.id,
                                        eventName: e.name,
                                        city: e.city,
                                        location: e.location,
                                      ) &&
                                      context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          loc.externalLinkOpenFailed,
                                        ),
                                      ),
                                    );
                                  }
                                }
                              : null,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if ((e.city != null && e.city!.isNotEmpty) ||
                                  (e.location != null &&
                                      e.location!.isNotEmpty))
                                const Icon(Icons.location_on),
                              Gaps.w8,
                              Flexible(
                                child: Text(
                                  '${e.city ?? ''} ${e.location ?? ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (offline)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 52),
                      child: WidgetsOfflineEventReference.schedule(
                        city: e.city,
                        location: e.location,
                        url: e.masterUrl,
                      ),
                    ),
                ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed:
                      onOpenOfflineCalendar ??
                      () {
                        context.read<ControllerPageMain>().changePage(
                          PageType.personalEvent,
                        );
                      },
                  child: Text(
                    upcoming.length > 5
                        ? loc.viewRemainingSchedules(upcoming.length - 5)
                        : loc.clickHereToSeeMore,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _scheduleStatusLabel(
  AppLocalizations loc,
  CalendarEvent event,
  DateTime now,
) {
  final startDate = event.startDate;
  if (startDate == null) return loc.upcomingSchedule;
  final startTime = event.startTime;
  final startsAt = DateTime(
    startDate.year,
    startDate.month,
    startDate.day,
    startTime?.hour ?? 0,
    startTime?.minute ?? 0,
  );
  final endDate = event.endDate ?? startDate;
  final endTime = event.endTime;
  final endsAt = endTime == null
      ? startTime == null
            ? DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59)
            : startsAt.add(const Duration(hours: 1))
      : DateTime(
          endDate.year,
          endDate.month,
          endDate.day,
          endTime.hour,
          endTime.minute,
        );
  if (!endsAt.isAfter(now)) return loc.scheduleAwaitingReview;
  if (!startsAt.isAfter(now)) return loc.scheduleAlreadyStarted;
  return loc.upcomingSchedule;
}

String _scheduleListTitle(
  AppLocalizations loc,
  CalendarEvent event,
  DateTime now,
) {
  final time = _scheduleDateTimeLabel(event, now);
  return [
    _scheduleStatusLabel(loc, event, now),
    if (time.isNotEmpty) time,
    event.name,
  ].join(' · ');
}

String _scheduleDateTimeLabel(CalendarEvent event, DateTime now) {
  final values = <String>[];
  final date = event.startDate;
  if (date != null && !DateUtils.isSameDay(date, now)) {
    values.add(date.formatDateString());
  }
  final start = event.startTime?.formatTimeString();
  final end = event.endTime?.formatTimeString();
  if (start != null && start.isNotEmpty) {
    values.add(end == null || end.isEmpty ? start : '$start–$end');
  }
  return values.join(' · ');
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.onPrimaryContainer),
          Gaps.w8,
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
