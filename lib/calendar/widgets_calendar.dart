// --- AppBar Widget ---
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/calendar/widgets_calendar_month_picker.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:provider/provider.dart';

class CalendarAppBar extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final VoidCallback? onAdd;
  final VoidCallback? onSharing;
  final ValueChanged<DateTime> onMonthSelected;
  final RouteViewScope Function()? captureMonthScope;
  final int firstYear;

  const CalendarAppBar({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onAdd,
    required this.onSharing,
    required this.onMonthSelected,
    this.captureMonthScope,
    this.firstYear = 1900,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final today = CalendarTodayScope.of(context);
    final monthLabel = locale.languageCode == 'zh'
        ? DateFormat('y/M').format(month)
        : DateFormat.yMMM(locale.toString()).format(month);
    final monthColor = DashboardNotebookTone.sage.accent(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final sharing = onSharing;
    final showSharing =
        sharing != null &&
        context.select<ControllerAuth, DataStorageLocation>(
              (auth) => auth.preferredStorage,
            ) ==
            DataStorageLocation.cloud;

    // 手機縮小，桌面維持原本大小
    final bool isSmallScreen = screenWidth < 500;

    // Use distinct phone/tablet sizes. Scaling directly from the screen made
    // tablet icons overlap, while a single small cap made them look undersized.
    final double controlSize = isSmallScreen ? 48 : 64;
    final double iconSize = isSmallScreen ? 32 : 42;

    Widget iconButton(IconData icon, VoidCallback? onTap, String tooltip) {
      return SizedBox(
        width: controlSize,
        height: controlSize,
        child: IconButton.filledTonal(
          style: IconButton.styleFrom(
            backgroundColor: monthColor.withValues(alpha: .10),
            foregroundColor: monthColor,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          icon: Icon(
            icon,
            size: iconSize,
            color: onTap == null ? null : monthColor,
          ),
          tooltip: tooltip,
          onPressed: onTap,
        ),
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: notebookPaper(context),
        border: Border.all(color: monthColor.withValues(alpha: .20)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showSharing) ...[
              iconButton(
                Icons.people_alt_outlined,
                sharing,
                loc.calendarSharing,
              ),
              Gaps.w8,
            ],
            iconButton(Icons.arrow_left_rounded, onPrevious, loc.previousMonth),
            Gaps.w8,
            SizedBox(
              width: controlSize,
              height: controlSize,
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                icon: Icon(Icons.today, size: iconSize, color: monthColor),
                tooltip: loc.today,
                onPressed: onToday,
              ),
            ),
            Gaps.w8,
            TextButton(
              onPressed: () async {
                final scope = captureMonthScope?.call();
                final route = ModalRoute.of(context);
                final picked = await showCalendarMonthPicker(
                  context: context,
                  visibleMonth: month,
                  today: today,
                  firstYear: firstYear,
                  scope: scope,
                );
                if (picked != null &&
                    context.mounted &&
                    route?.isCurrent != false &&
                    scope?.isCurrent() != false) {
                  onMonthSelected(picked);
                }
              },
              child: Text(
                monthLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: isSmallScreen ? 18 : 28,
                  color: monthColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            iconButton(Icons.arrow_right_rounded, onNext, loc.nextMonth),
            Gaps.w8,
            iconButton(Icons.add, onAdd, loc.addSchedule),
          ],
        ),
      ),
    );
  }
}

// --- Calendar Body Widget ---
class CalendarBody extends StatelessWidget {
  final CalendarMonthPageController pageController;
  final ControllerCalendar controllerCalendar;

  const CalendarBody({
    super.key,
    required this.controllerCalendar,
    required this.pageController,
  });

  @override
  Widget build(BuildContext context) {
    return Selector<
      ControllerCalendar,
      ({
        bool loading,
        bool failed,
        bool hasSnapshot,
        bool retryingEvents,
        bool holidaysUnavailable,
        bool retryingHolidays,
        DateTime month,
      })
    >(
      selector: (_, controller) => (
        loading: controller.visibleEventsLoading,
        failed: controller.visibleMonthLoad.failed,
        hasSnapshot: controller.visibleMonthSnapshot != null,
        retryingEvents: controller.retryingVisibleEvents,
        holidaysUnavailable: controller.visibleHolidaysUnavailable,
        retryingHolidays: controller.retryingVisibleHolidays,
        month: controller.currentMonth,
      ),
      builder: (_, status, pager) => CalendarViewport(
        weekdayHeader: Selector<ControllerCalendar, DateTime>(
          selector: (_, controller) => controller.currentMonth,
          builder: (_, month, _) => WeekDayHeader(month: month),
        ),
        loading: status.loading,
        eventsFailed: status.failed,
        hasSnapshot: status.hasSnapshot,
        retryingEvents: status.retryingEvents,
        holidaysUnavailable: status.holidaysUnavailable,
        retryingHolidays: status.retryingHolidays,
        onRetryHolidays: controllerCalendar.visibleHolidayRetry,
        onRetry: controllerCalendar.visibleMonthRetry,
        monthView: pager!,
      ),
      child: CalendarMonthPager(
        controller: pageController,
        onPageChanged: (index) async {
          if (index == controllerCalendar.pageIndex) return;
          final newMonth = controllerCalendar.pageIndexToMonth(index: index);
          await controllerCalendar.goToMonth(month: newMonth);
        },
        itemBuilder: (context, index) {
          final monthToShow = controllerCalendar.pageIndexToMonth(index: index);
          return CalendarMonthGrid(
            key: ValueKey(monthToShow.toMonthKey()),
            month: monthToShow,
            weeks: controllerCalendar.getWeeks(month: monthToShow),
            changes: controllerCalendar,
            readRows: (week) => controllerCalendar.getEventRowsForWeek(
              month: monthToShow,
              weekIndex: week,
            ),
            onDayPressed: (context, date) => openDayDialog(
              context,
              controllerCalendar,
              date,
              onMonthChanged: () =>
                  pageController.showMonth(controllerCalendar.pageIndex),
            ),
            eventColor: controllerCalendar.eventOwnerColor,
          );
        },
      ),
    );
  }
}

/// Keeps toolbar navigation separate from user swipes. Jumps are immediate so
/// an old animation cannot override the last requested month.
class CalendarMonthPageController extends PageController {
  CalendarMonthPageController({required super.initialPage})
    : super(keepPage: false);

  bool _synchronizing = false;

  void showMonth(int index) {
    if (!hasClients || page == index) return;
    _synchronizing = true;
    try {
      jumpToPage(index);
    } finally {
      _synchronizing = false;
    }
  }
}

/// Month toolbar consumers supply their own navigation and data loading.
/// The gesture and page state are shared; each controller supplies its month.
class CalendarMonthPager extends StatelessWidget {
  const CalendarMonthPager({
    super.key,
    required this.controller,
    required this.onPageChanged,
    required this.itemBuilder,
  });

  final CalendarMonthPageController controller;
  final ValueChanged<int> onPageChanged;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: controller,
    onPageChanged: (index) {
      if (!controller._synchronizing) onPageChanged(index);
    },
    itemBuilder: itemBuilder,
  );
}

class CalendarViewport extends StatelessWidget {
  const CalendarViewport({
    super.key,
    required this.weekdayHeader,
    required this.monthView,
    this.loading = false,
    this.eventsFailed = false,
    this.hasSnapshot = false,
    this.retryingEvents = false,
    this.onRetry,
    this.holidaysUnavailable = false,
    this.retryingHolidays = false,
    this.onRetryHolidays,
  });
  final Widget weekdayHeader;
  final Widget monthView;
  final bool loading, eventsFailed, hasSnapshot, retryingEvents;
  final VoidCallback? onRetry;
  final bool holidaysUnavailable, retryingHolidays;
  final VoidCallback? onRetryHolidays;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final eventsWarning = eventsFailed || retryingEvents;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        children: [
          weekdayHeader,
          if (loading || eventsWarning)
            _CalendarReadNotice(
              message: eventsWarning
                  ? (hasSnapshot
                        ? loc.calendarShowingPreviousEvents
                        : loc.dashboardLoadFailed)
                  : (hasSnapshot
                        ? loc.calendarRefreshingEvents
                        : loc.calendarLoadingEvents),
              warning: eventsWarning,
              busy: loading,
              keepRetry: eventsWarning,
              onRetry: onRetry,
              icon: Icons.event_note_outlined,
            ),
          if (holidaysUnavailable || retryingHolidays)
            _CalendarReadNotice(
              message: loc.calendarHolidaysUnavailable,
              warning: true,
              busy: retryingHolidays,
              keepRetry: true,
              onRetry: loading ? null : onRetryHolidays,
              icon: Icons.event_available_outlined,
            ),
          Expanded(child: monthView),
        ],
      ),
    );
  }
}

class _CalendarReadNotice extends StatelessWidget {
  const _CalendarReadNotice({
    required this.message,
    required this.warning,
    required this.busy,
    required this.keepRetry,
    required this.onRetry,
    required this.icon,
  });

  final String message;
  final bool warning, busy, keepRetry;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final ink = warning
        ? DashboardNotebookTone.honey.accent(context)
        : chrome.ink;
    final indicator = SizedBox.square(
      dimension: 16,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: ink,
        semanticsLabel: loc.loading,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Semantics(
        liveRegion: true,
        child: Material(
          color: warning
              ? DashboardNotebookTone.honey.paperTint(context)
              : notebookPaper(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: chrome.line),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              children: [
                Icon(icon, size: 18, color: ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(message, style: TextStyle(color: ink)),
                ),
                if (keepRetry)
                  TextButton.icon(
                    onPressed: busy ? null : onRetry,
                    style: TextButton.styleFrom(foregroundColor: ink),
                    icon: busy
                        ? indicator
                        : const Icon(Icons.refresh, size: 16),
                    label: Text(loc.retry),
                  )
                else if (busy)
                  Padding(padding: const EdgeInsets.all(8), child: indicator),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WeekDayHeader extends StatelessWidget {
  final DateTime month;

  const WeekDayHeader({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!; // ✅ 直接讀 context
    final shortestSide = MediaQuery.sizeOf(context).shortestSide;
    final labelSize = (shortestSide * 0.03).clamp(13.0, 20.0);
    final today = CalendarTodayScope.of(context);
    final isCurrentMonth = DateUtils.isSameMonth(month, today);
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    final colors = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: List.generate(7, (index) {
        String weekday = [
          loc.weekDaySun,
          loc.weekDayMon,
          loc.weekDayTue,
          loc.weekDayWed,
          loc.weekDayThu,
          loc.weekDayFri,
          loc.weekDaySat,
        ][index];

        bool isTodayWeekDay = isCurrentMonth && today.weekday % 7 == index;

        return Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 5),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: isTodayWeekDay
                ? BoxDecoration(
                    color: sage.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(10),
                  )
                : null,
            alignment: Alignment.center,
            child: Text(
              weekday,
              style: TextStyle(
                fontSize: labelSize,
                fontWeight: FontWeight.bold,
                color: isTodayWeekDay
                    ? sage
                    : (index == 0 || index == 6)
                    ? clay
                    : colors.onSurfaceVariant,
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// The same month grid observes either controller without knowing its source.
class CalendarMonthGrid extends StatefulWidget {
  const CalendarMonthGrid({
    super.key,
    required this.month,
    required this.weeks,
    required this.changes,
    required this.readRows,
    required this.onDayPressed,
    required this.eventColor,
  });

  final DateTime month;
  final List<List<DateTime>> weeks;
  final Listenable changes;
  final List<EventWithRow> Function(int) readRows;
  final Future<void> Function(BuildContext, DateTime) onDayPressed;
  final Color Function(EventItem) eventColor;

  @override
  State<CalendarMonthGrid> createState() => _CalendarMonthGridState();
}

class _CalendarMonthGridState extends State<CalendarMonthGrid> {
  final _selection = ValueNotifier<DateTime?>(null);
  int _tap = 0;

  Future<void> _openDay(BuildContext context, DateTime date) async {
    final tap = ++_tap;
    _selection.value = date;
    try {
      await widget.onDayPressed(context, date);
    } finally {
      if (mounted && tap == _tap) _selection.value = null;
    }
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var index = 0; index < widget.weeks.length; index++)
        Expanded(child: _buildWeek(index, widget.weeks[index])),
    ],
  );

  Widget _buildWeek(int index, List<DateTime> week) => _ObservedCalendarWeek(
    changes: widget.changes,
    readRows: () => widget.readRows(index),
    buildGrid: (context, rows) => _CalendarWeekGrid(
      week: week,
      displayedMonth: widget.month,
      weekEvents: rows,
      onDayPressed: (date) => _openDay(context, date),
      eventColor: widget.eventColor,
      selection: _selection,
    ),
  );
}

class _ObservedCalendarWeek extends StatefulWidget {
  const _ObservedCalendarWeek({
    required this.changes,
    required this.readRows,
    required this.buildGrid,
  });

  final Listenable changes;
  final List<EventWithRow> Function() readRows;
  final Widget Function(BuildContext, List<EventWithRow>) buildGrid;

  @override
  State<_ObservedCalendarWeek> createState() => _ObservedCalendarWeekState();
}

class _ObservedCalendarWeekState extends State<_ObservedCalendarWeek> {
  late List<EventWithRow> _rows;

  @override
  void initState() {
    super.initState();
    _rows = widget.readRows();
    widget.changes.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(_ObservedCalendarWeek oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changes != widget.changes) {
      oldWidget.changes.removeListener(_onChanged);
      widget.changes.addListener(_onChanged);
    }
    _rows = widget.readRows();
  }

  void _onChanged() {
    final rows = widget.readRows();
    if (!listEquals(_rows, rows)) setState(() => _rows = rows);
  }

  @override
  void dispose() {
    widget.changes.removeListener(_onChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.buildGrid(context, _rows);
}

class _CalendarDateLabel extends StatelessWidget {
  const _CalendarDateLabel({
    required this.date,
    required this.isFromOtherMonth,
    required this.selected,
  });

  final DateTime date;
  final bool isFromOtherMonth;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(date, CalendarTodayScope.of(context));
    final colors = Theme.of(context).colorScheme;
    final accent = DashboardNotebookTone.sage.accent(context);
    final weekend =
        date.weekday == DateTime.sunday || date.weekday == DateTime.saturday;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? accent
            : today
            ? accent.withValues(alpha: .15)
            : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: Text(
          '${date.day}',
          maxLines: 1,
          style: TextStyle(
            fontWeight: today || selected ? FontWeight.w800 : FontWeight.w600,
            color: selected
                ? notebookPaper(context)
                : today
                ? accent
                : isFromOtherMonth
                ? colors.onSurfaceVariant
                : weekend
                ? DashboardNotebookTone.clay.accent(context)
                : colors.onSurface,
          ),
        ),
      ),
    );
  }
}

/// Presentation of a seven-day row, independent of the data source.
class _CalendarWeekGrid extends StatelessWidget {
  const _CalendarWeekGrid({
    required this.week,
    required this.displayedMonth,
    required this.weekEvents,
    required this.onDayPressed,
    required this.eventColor,
    required this.selection,
  });

  final List<DateTime> week;
  final DateTime displayedMonth;
  final List<EventWithRow> weekEvents;
  final Future<void> Function(DateTime) onDayPressed;
  final Color Function(EventItem) eventColor;
  final ValueListenable<DateTime?> selection;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / 7;
        final colors = Theme.of(context).colorScheme;
        final paper = notebookPaper(context);
        final accent = DashboardNotebookTone.sage.accent(context);
        final clay = DashboardNotebookTone.clay.accent(context);
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final dateCellHeight = MediaQuery.textScalerOf(context).scale(14) + 12;
        const eventHeight = 22.0;
        return Stack(
          children: [
            ValueListenableBuilder(
              valueListenable: selection,
              builder: (context, selected, _) => Row(
                children: [
                  for (final date in week)
                    Expanded(
                      child: _buildDate(
                        context,
                        date,
                        DateUtils.isSameDay(selected, date),
                        paper,
                        accent,
                      ),
                    ),
                ],
              ),
            ),
            ...weekEvents.map((eventWithRow) {
              final event = eventWithRow.event;
              final startIndex = eventWithRow.startIndex;
              final spanDays = eventWithRow.spanDays;
              final owner = event.isHoliday ? clay : eventColor(event);
              final ink = colors.onSurface;
              DateTime dateAt(double x) {
                final offset = (x / cellWidth).floor().clamp(0, spanDays - 1);
                return eventWithRow.dateAtOffset(
                  rtl ? spanDays - 1 - offset : offset,
                );
              }

              return PositionedDirectional(
                top: dateCellHeight + eventHeight * eventWithRow.rowIndex,
                start: startIndex * cellWidth,
                end: (7 - (startIndex + spanDays)) * cellWidth,
                height: eventHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (details) =>
                      onDayPressed(dateAt(details.localPosition.dx)),
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 1,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(
                        owner.withValues(alpha: .23),
                        paper,
                      ),
                      border: Border.all(color: owner.withValues(alpha: .60)),
                      borderRadius: BorderRadiusDirectional.horizontal(
                        start: (eventWithRow.startsHere
                            ? const Radius.circular(6)
                            : Radius.zero),
                        end: (eventWithRow.endsHere
                            ? const Radius.circular(6)
                            : Radius.zero),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 0),
                    alignment: Alignment.centerLeft,
                    child: Center(
                      child: Text(
                        event.name,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                          color: ink,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildDate(
    BuildContext context,
    DateTime date,
    bool selected,
    Color paper,
    Color accent,
  ) {
    final colors = Theme.of(context).colorScheme;
    final otherMonth = !DateUtils.isSameMonth(date, displayedMonth);
    final today = DateUtils.isSameDay(date, CalendarTodayScope.of(context));
    final fill = Color.alphaBlend(
      accent.withValues(
        alpha: selected
            ? .20
            : today
            ? .09
            : 0,
      ),
      otherMonth ? colors.surfaceContainerLow : paper,
    );
    return Semantics(
      label: MaterialLocalizations.of(context).formatFullDate(date),
      button: true,
      selected: selected,
      onTap: () => onDayPressed(date),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: Material(
          color: fill,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: selected
                  ? accent
                  : colors.outlineVariant.withValues(alpha: .45),
            ),
          ),
          child: InkWell(
            onTap: () => onDayPressed(date),
            child: Align(
              alignment: Alignment.topCenter,
              child: _CalendarDateLabel(
                date: date,
                isFromOtherMonth: otherMonth,
                selected: selected,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
