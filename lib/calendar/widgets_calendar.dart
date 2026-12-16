// --- AppBar Widget ---
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart'
    show DateTimeCompare, showMonthYearPicker;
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

  const CalendarAppBar({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onAdd,
    required this.onSharing,
    required this.onMonthSelected,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);
    final monthLabel = locale.languageCode == 'zh'
        ? DateFormat('y/M').format(month)
        : DateFormat.yM(locale.toString()).format(month);
    final monthColor = DateTimeCompare.isCurrentMonth(month)
        ? Colors.blueAccent
        : Colors.black;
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
        child: IconButton(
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

    return SizedBox(
      width: double.infinity,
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
            GestureDetector(
              onTap: () => showMonthYearPicker(
                context: context,
                initialDate: month,
                onChanged: onMonthSelected,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 4 : 8,
                ),
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 18 : 28,
                    color: monthColor,
                    fontWeight: FontWeight.bold,
                  ),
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
    return Selector<ControllerCalendar, DateTime>(
      selector: (_, _) => DateUtils.dateOnly(DateTime.now()),
      builder: (_, _, _) =>
          Selector<
            ControllerCalendar,
            ({
              bool loading,
              bool failed,
              bool holidaysUnavailable,
              bool retryingHolidays,
            })
          >(
            selector: (_, controller) => (
              loading: controller.visibleMonthLoad.loading,
              failed: controller.visibleMonthLoad.failed,
              holidaysUnavailable: controller.visibleHolidaysUnavailable,
              retryingHolidays: controller.retryingVisibleHolidays,
            ),
            builder: (_, status, pager) => CalendarViewport(
              weekdayHeader: Selector<ControllerCalendar, bool>(
                selector: (_, controller) =>
                    DateTimeCompare.isCurrentMonth(controller.currentMonth),
                builder: (_, current, _) =>
                    WeekDayHeader(isCurrentMonth: current),
              ),
              loading: status.loading,
              holidaysUnavailable: status.holidaysUnavailable,
              retryingHolidays: status.retryingHolidays,
              onRetryHolidays: controllerCalendar.retryVisibleHolidays,
              onRetry: status.failed
                  ? controllerCalendar.retryVisibleMonth
                  : null,
              monthView: pager!,
            ),
            child: CalendarMonthPager(
              controller: pageController,
              onPageChanged: (index) async {
                if (index == controllerCalendar.pageIndex) return;
                final newMonth = controllerCalendar.pageIndexToMonth(
                  index: index,
                );
                await controllerCalendar.goToMonth(month: newMonth);
              },
              itemBuilder: (context, index) {
                final monthToShow = controllerCalendar.pageIndexToMonth(
                  index: index,
                );
                return CalendarMonthView(
                  key: ValueKey(monthToShow.toMonthKey()), // ✅ 用顯示月份決定 key
                  controllerCalendar: controllerCalendar,
                  displayedMonth: monthToShow,
                  onMonthChanged: () =>
                      pageController.showMonth(controllerCalendar.pageIndex),
                );
              },
            ),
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
    this.onRetry,
    this.holidaysUnavailable = false,
    this.retryingHolidays = false,
    this.onRetryHolidays,
  });
  final Widget weekdayHeader;
  final Widget monthView;
  final bool loading;
  final VoidCallback? onRetry;
  final bool holidaysUnavailable, retryingHolidays;
  final VoidCallback? onRetryHolidays;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      weekdayHeader,
      if (loading) const LinearProgressIndicator(),
      if (onRetry case final retry?) WidgetsLoadError(onRetry: retry),
      if (holidaysUnavailable || retryingHolidays)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(AppLocalizations.of(context)!.calendarHolidaysUnavailable),
              if (onRetryHolidays != null || retryingHolidays)
                TextButton.icon(
                  onPressed: loading || retryingHolidays
                      ? null
                      : onRetryHolidays,
                  icon: SizedBox.square(
                    dimension: 16,
                    child: retryingHolidays
                        ? const CircularProgressIndicator(strokeWidth: 2)
                        : const Icon(Icons.refresh, size: 16),
                  ),
                  label: Text(AppLocalizations.of(context)!.retry),
                ),
            ],
          ),
        ),
      Expanded(child: monthView),
    ],
  );
}

class CalendarMonthRows extends StatelessWidget {
  const CalendarMonthRows({
    super.key,
    required this.weeks,
    required this.buildWeek,
  });
  final List<List<DateTime>> weeks;
  final Widget Function(int, List<DateTime>) buildWeek;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var index = 0; index < weeks.length; index++)
        Expanded(child: buildWeek(index, weeks[index])),
    ],
  );
}

class WeekDayHeader extends StatelessWidget {
  final bool isCurrentMonth;

  const WeekDayHeader({super.key, required this.isCurrentMonth});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!; // ✅ 直接讀 context
    final shortestSide = MediaQuery.sizeOf(context).shortestSide;
    final labelSize = (shortestSide * 0.03).clamp(13.0, 20.0);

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

        bool isTodayWeekDay =
            isCurrentMonth && DateTime.now().weekday == index + 1;

        return Expanded(
          child: Container(
            decoration: isTodayWeekDay
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.blueAccent),
                  )
                : null,
            alignment: Alignment.center,
            child: Text(
              weekday,
              style: TextStyle(
                fontSize: labelSize,
                fontWeight: FontWeight.bold,
                color: isTodayWeekDay ? Colors.blueAccent : Colors.black,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class CalendarMonthView extends StatelessWidget {
  final ControllerCalendar controllerCalendar;
  final DateTime displayedMonth;
  final VoidCallback? onMonthChanged;

  const CalendarMonthView({
    super.key,
    required this.controllerCalendar,
    required this.displayedMonth,
    this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final weeks = controllerCalendar.getWeeks(month: displayedMonth);

    return CalendarMonthRows(
      weeks: weeks,
      buildWeek: (index, week) => WeekRow(
        controllerCalendar: controllerCalendar,
        week: week,
        displayedMonth: displayedMonth,
        weekIndex: index,
        onMonthChanged: onMonthChanged,
      ),
    );
  }
}

class WeekRow extends StatelessWidget {
  final ControllerCalendar controllerCalendar;
  final List<DateTime> week;
  final DateTime displayedMonth;
  final int weekIndex; // ✅ 提升為屬性
  final VoidCallback? onMonthChanged;
  const WeekRow({
    super.key,
    required this.controllerCalendar,
    required this.week,
    required this.displayedMonth,
    required this.weekIndex,
    this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) =>
      Selector<ControllerCalendar, List<EventWithRow>>(
        selector: (_, controller) => controller.getEventRowsForWeek(
          month: displayedMonth,
          weekIndex: weekIndex,
        ),
        shouldRebuild: (prev, next) => !listEquals(prev, next),
        builder: (context, weekEvents, _) => CalendarWeekGrid(
          week: week,
          displayedMonth: displayedMonth,
          weekEvents: weekEvents,
          onDayPressed: (date) => openDayDialog(
            context,
            controllerCalendar,
            date,
            onMonthChanged: onMonthChanged,
          ),
          eventColor: controllerCalendar.eventOwnerColor,
        ),
      );
}

/// Presentation of a seven-day row, independent of the data source.
class CalendarWeekGrid extends StatelessWidget {
  const CalendarWeekGrid({
    super.key,
    required this.week,
    required this.displayedMonth,
    required this.weekEvents,
    required this.onDayPressed,
    required this.eventColor,
  });

  final List<DateTime> week;
  final DateTime displayedMonth;
  final List<EventWithRow> weekEvents;
  final Future<void> Function(DateTime) onDayPressed;
  final Color Function(EventItem) eventColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / 7;
        const dateCellHeight = 28.0; // 日期格子高度固定

        final eventHeight = 22.0; //eventAreaHeight / maxEventRows;
        final now = DateTime.now();
        return Stack(
          children: [
            Row(
              //key: weekRowKey,
              children: week.map((date) {
                bool isFromOtherMonth = date.month != displayedMonth.month;
                bool isToday =
                    date.day == now.day &&
                    date.month == now.month &&
                    date.year == now.year;

                return Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      await onDayPressed(date);
                    },
                    child: Container(
                      margin: Insets.e0,
                      decoration: BoxDecoration(
                        color: isFromOtherMonth
                            ? Colors.grey[100]
                            : Colors.transparent,
                        border: Border.all(color: Colors.black12),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          isToday
                              ? Container(
                                  padding: Insets.all2,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.blueAccent,
                                    ),
                                  ),
                                  child: Text(
                                    '${date.day}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blueAccent,
                                    ),
                                  ),
                                )
                              : Text(
                                  '${date.day}',
                                  style: TextStyle(
                                    color: isFromOtherMonth
                                        ? Colors.grey
                                        : Colors.black,
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            // 3. 使用 controller 已計算的事件分組來畫事件條
            Stack(
              children: weekEvents.map((eventWithRow) {
                final event = eventWithRow.event;
                final rowIndex = eventWithRow.rowIndex;

                final startIndex = eventWithRow.startIndex;
                final spanDays = eventWithRow.spanDays;

                return PositionedDirectional(
                  top:
                      dateCellHeight +
                      eventHeight *
                          rowIndex, // ✅ 自適應 top: 28 + 23.0 * rowIndex,
                  start: startIndex * cellWidth,
                  end: (7 - (startIndex + spanDays)) * cellWidth,
                  height: eventHeight, //height: 22,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) async {
                      // 算出第幾格（哪一天）
                      final tapX = details.localPosition.dx;
                      final tappedDate = eventWithRow.dateAtOffset(
                        (tapX / cellWidth).floor(),
                      );
                      // 4. 呼叫 dialog，並傳入正確的日期
                      await onDayPressed(tappedDate);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: event.isTaiwanHoliday
                            ? Colors.redAccent
                            : (event.isHoliday
                                  ? Colors.transparent
                                  : eventColor(event)),
                        borderRadius: BorderRadiusDirectional.horizontal(
                          start: (eventWithRow.startsHere
                              ? const Radius.circular(2)
                              : Radius.zero),
                          end: (eventWithRow.endsHere
                              ? const Radius.circular(2)
                              : Radius.zero),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      alignment: Alignment.centerLeft,
                      child: Center(
                        child: Text(
                          event.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                            color: !event.isTaiwanHoliday && event.isHoliday
                                ? Colors.grey
                                : Colors.white,
                            overflow: TextOverflow.clip, //.ellipsis,
                          ),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }
}
