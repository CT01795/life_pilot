import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_today_life_overview.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_schedule_overview.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_schedule_timing.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_notebook_card.dart';

class TodayLifeOverviewCard extends StatelessWidget {
  const TodayLifeOverviewCard({
    super.key,
    required this.onSchedulePressed,
    required this.onAccountingPressed,
    required this.onPointsPressed,
    required this.onAccountingQuickAdd,
    required this.onPointsQuickAdd,
    this.accountingQuickAddEnabled = true,
    this.pointsQuickAddEnabled = true,
    this.onDiscoverEvents,
    this.onDiscoverPlaces,
    this.onAddSchedule,
    this.onRetrySchedule,
    this.scheduleFailed = false,
    required this.overview,
    this.showPoints = true,
  });

  final VoidCallback onSchedulePressed;
  final VoidCallback onAccountingPressed;
  final VoidCallback onPointsPressed;
  final VoidCallback? onAccountingQuickAdd;
  final VoidCallback? onPointsQuickAdd;
  final bool accountingQuickAddEnabled;
  final bool pointsQuickAddEnabled;
  final VoidCallback? onDiscoverEvents;
  final VoidCallback? onDiscoverPlaces;
  final VoidCallback? onAddSchedule;
  final Future<void> Function()? onRetrySchedule;
  final bool scheduleFailed;
  final TodayLifeOverview overview;
  final bool showPoints;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final sage = DashboardNotebookTone.sage.accent(context);
    final now = DateTime.now();
    final scheduleOverview = ModelScheduleOverview.from(overview.events, now);
    final eventCount = scheduleOverview.todayCount;
    final nextEvent =
        scheduleOverview.nextPlannedEvent ?? scheduleOverview.nextEvent;
    final accounting = overview.accounting;
    final points = overview.points;
    final accountingTotal = accounting.total ?? 0;
    final pointsTotal = points.total ?? 0;
    final currency = overview.currency;
    final hasAccountingAccount = accounting.hasAccount;
    final hasPointAccount = points.hasAccount;
    final numberFormats = _OverviewNumberFormats.forLocale(loc.localeName);

    return DashboardNotebookCard(
      tone: DashboardNotebookTone.sage,
      prominent: true,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc.todayLifeOverview,
                        style: text.labelLarge?.copyWith(color: sage),
                      ),
                      Text(
                        DateFormat.MMMd(loc.localeName).format(now),
                        style: text.headlineMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        DateFormat.EEEE(loc.localeName).format(now),
                        style: text.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: sage.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.eco_outlined, color: sage),
                  ),
                ),
              ],
            ),
            if (scheduleFailed) ...[
              Gaps.h8,
              if (onRetrySchedule case final retry?)
                DashboardLoadFailure(onRetry: retry)
              else
                Text(loc.dashboardLoadFailed),
            ],
            if (nextEvent != null) ...[
              Gaps.h12,
              Tooltip(
                message: loc.jumpToScheduleSection,
                child: Material(
                  color: colors.surface.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: onSchedulePressed,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.next_plan_outlined, color: colors.primary),
                          Gaps.w12,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  scheduleOverview.nextPlannedEvent == null &&
                                          scheduleOverview.nextEventNeedsReview
                                      ? loc.scheduleAwaitingReview
                                      : loc.upcomingSchedule,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      ),
                                ),
                                Text(
                                  nextEvent.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                if (_nextEventTiming(context, nextEvent, now)
                                    case final timing?)
                                  Text(
                                    timing,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: colors.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                if (_nextEventDetails(context, nextEvent)
                                    case final details?)
                                  Text(
                                    details,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ] else if (!scheduleFailed && !overview.scheduleReady) ...[
              Gaps.h12,
              Row(
                children: [
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  Gaps.w12,
                  Expanded(child: Text(loc.loading)),
                ],
              ),
            ] else if (!scheduleFailed &&
                overview.scheduleReady &&
                eventCount == 0) ...[
              Gaps.h12,
              Text(loc.calendarDayEmpty, style: text.titleMedium),
              if (onAddSchedule case final add?)
                FilledButton.tonalIcon(
                  onPressed: add,
                  icon: const Icon(Icons.add),
                  label: Text(loc.addSchedule),
                ),
            ] else if ((overview.scheduleReady && !scheduleFailed
                    ? scheduleOverview.nextFreeAt
                    : null)
                case final freeAt?) ...[
              Gaps.h12,
              _WrappingOverviewAction(
                icon: Icons.free_breakfast_outlined,
                label: loc.nextFreeHour(
                  MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(TimeOfDay.fromDateTime(freeAt)),
                  MaterialLocalizations.of(context).formatTimeOfDay(
                    TimeOfDay.fromDateTime(
                      freeAt.add(const Duration(hours: 1)),
                    ),
                  ),
                ),
                tooltip: loc.jumpToScheduleSection,
                onPressed: onSchedulePressed,
              ),
            ],
            if (scheduleOverview.todayConflictCount > 0) ...[
              Gaps.h8,
              _ScheduleConflictBanner(
                message: loc.scheduleConflictToday(
                  scheduleOverview.todayConflictCount,
                ),
                tooltip: loc.jumpToScheduleSection,
                onPressed: onSchedulePressed,
              ),
            ],
            if (scheduleOverview.tomorrowConflictCount > 0) ...[
              Gaps.h8,
              _ScheduleConflictBanner(
                message: loc.scheduleConflictTomorrow(
                  scheduleOverview.tomorrowConflictCount,
                ),
                tooltip: loc.jumpToScheduleSection,
                onPressed: onSchedulePressed,
              ),
            ],
            if (overview.scheduleReady &&
                scheduleOverview.tomorrowCount > 0) ...[
              Gaps.h8,
              ActionChip(
                avatar: const Icon(Icons.upcoming_outlined, size: 18),
                label: Text(
                  loc.tomorrowScheduleCount(scheduleOverview.tomorrowCount),
                ),
                tooltip: loc.jumpToScheduleSection,
                onPressed: onSchedulePressed,
              ),
            ],
            if (scheduleOverview.overdueCount > 0) ...[
              Gaps.h8,
              ActionChip(
                avatar: Icon(
                  Icons.notification_important_outlined,
                  size: 18,
                  color: colors.error,
                ),
                label: Text(
                  loc.scheduleNeedsReviewCount(scheduleOverview.overdueCount),
                ),
                tooltip: loc.jumpToScheduleSection,
                onPressed: onSchedulePressed,
              ),
            ],
            if (overview.scheduleReady &&
                !scheduleFailed &&
                eventCount == 0 &&
                (onDiscoverEvents != null || onDiscoverPlaces != null)) ...[
              Gaps.h12,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onDiscoverEvents case final openEvents?)
                    _OverviewAction(
                      icon: Icons.celebration_outlined,
                      label: loc.findRecommendedEvent,
                      onPressed: openEvents,
                    ),
                  if (onDiscoverPlaces case final openPlaces?)
                    _OverviewAction(
                      icon: Icons.attractions_outlined,
                      label: loc.findRecommendedPlace,
                      onPressed: openPlaces,
                    ),
                ],
              ),
            ],
            Gaps.h12,
            LayoutBuilder(
              builder: (context, constraints) {
                final tileCount = showPoints && constraints.maxWidth >= 240
                    ? 2
                    : 1;
                final tileWidth =
                    (constraints.maxWidth - (tileCount - 1) * 8) / tileCount;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _OverviewMetric(
                      width: tileWidth,
                      icon: Icons.account_balance_wallet_outlined,
                      label: loc.todayIncomeExpense,
                      value: !accounting.ready
                          ? '—'
                          : hasAccountingAccount
                          ? '${numberFormats.decimal.format(accountingTotal)} $currency'
                                .trim()
                          : loc.selectAccount,
                      accentColor: !hasAccountingAccount
                          ? colors.secondary
                          : accountingTotal < 0
                          ? colors.error
                          : DashboardNotebookTone.clay.accent(context),
                      isLoading: accounting.loading,
                      tooltip: loc.jumpToAccountingSection,
                      onPressed: onAccountingPressed,
                    ),
                    if (showPoints)
                      _OverviewMetric(
                        width: tileWidth,
                        icon: Icons.stars_outlined,
                        label: loc.todayPoints,
                        value: !points.ready
                            ? '—'
                            : hasPointAccount
                            ? numberFormats.integer.format(pointsTotal)
                            : loc.selectAccount,
                        accentColor: !hasPointAccount
                            ? colors.secondary
                            : pointsTotal < 0
                            ? colors.error
                            : DashboardNotebookTone.honey.accent(context),
                        isLoading: points.loading,
                        tooltip: loc.jumpToPointsSection,
                        onPressed: onPointsPressed,
                      ),
                  ],
                );
              },
            ),
            Gaps.h12,
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onAccountingQuickAdd case final quickAccounting?)
                  _OverviewAction(
                    icon: Icons.add_card_outlined,
                    label: loc.quickAddAccounting,
                    onPressed: accountingQuickAddEnabled
                        ? quickAccounting
                        : null,
                  ),
                if (showPoints && onPointsQuickAdd != null)
                  _OverviewAction(
                    icon: Icons.add_circle_outline,
                    label: loc.quickAddPoints,
                    onPressed: pointsQuickAddEnabled ? onPointsQuickAdd : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _nextEventDetails(BuildContext context, CalendarEvent event) {
    final now = DateTime.now();
    final values = <String>[
      if (event.startDate case final date? when !DateUtils.isSameDay(date, now))
        MaterialLocalizations.of(context).formatMediumDate(date),
      if (event.startTime != null)
        MaterialLocalizations.of(context).formatTimeOfDay(event.startTime!),
      if (event.location?.trim().isNotEmpty == true) event.location!.trim(),
    ];
    return values.isEmpty ? null : values.join(' · ');
  }

  String? _nextEventTiming(
    BuildContext context,
    CalendarEvent event,
    DateTime now,
  ) {
    final timing = ModelScheduleTiming.forEvent(event, now);
    if (timing == null) return null;
    final loc = AppLocalizations.of(context)!;
    return switch (timing.kind) {
      ScheduleTimingKind.needsReview => loc.scheduleNeedsReview,
      ScheduleTimingKind.alreadyStarted => loc.scheduleAlreadyStarted,
      ScheduleTimingKind.minutes => loc.scheduleStartsInMinutes(timing.amount),
      ScheduleTimingKind.hours => loc.scheduleStartsInHours(timing.amount),
    };
  }
}

class _OverviewNumberFormats {
  const _OverviewNumberFormats({required this.decimal, required this.integer});

  factory _OverviewNumberFormats.forLocale(String locale) => _cache.putIfAbsent(
    locale,
    () => _OverviewNumberFormats(
      decimal: NumberFormat('#,##0.##', locale),
      integer: NumberFormat('#,##0', locale),
    ),
  );

  static final Map<String, _OverviewNumberFormats> _cache = {};

  final NumberFormat decimal;
  final NumberFormat integer;
}

class _ScheduleConflictBanner extends StatelessWidget {
  const _ScheduleConflictBanner({
    required this.message,
    required this.tooltip,
    required this.onPressed,
  });

  final String message;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(Icons.event_busy_outlined, color: colors.onErrorContainer),
                Gaps.w8,
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.onErrorContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.onErrorContainer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewAction extends StatelessWidget {
  const _OverviewAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
      tooltip: label,
    );
  }
}

class _WrappingOverviewAction extends StatelessWidget {
  const _WrappingOverviewAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Material(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: colors.onSecondaryContainer),
                  Gaps.w8,
                  Flexible(
                    child: Text(
                      label,
                      softWrap: true,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.width,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.isLoading,
    required this.tooltip,
    required this.onPressed,
  });

  final double width;
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final bool isLoading;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: width,
        child: Material(
          color: colors.surface.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: .10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 19, color: accentColor),
                  ),
                  Gaps.w8,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        if (isLoading && value == '—')
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Text(
                            value,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
