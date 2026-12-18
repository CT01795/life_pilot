import 'dart:async';
import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/model_calendar_creation_date.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/calendar/service_calendar_sharing.dart';
import 'package:life_pilot/calendar/widgets_calendar.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_read_feedback.dart';
import 'package:life_pilot/calendar/widgets_calendar_sharing_dialog.dart';
import 'package:provider/provider.dart';

class PageCalendar extends StatefulWidget {
  const PageCalendar({super.key});

  @override
  State<PageCalendar> createState() => _PageCalendarState();
}

class _PageCalendarState extends State<PageCalendar> {
  late final ControllerCalendar controller;
  late final CalendarMonthPageController pageController;
  bool _isInitialized = false;
  late final CalendarDayRollover _rollover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isInitialized) return; // 避免重複初始化
    controller = context.read<ControllerCalendar>();
    _rollover = CalendarDayRollover(
      () => unawaited(controller.checkRecurringEvents(force: true)),
    );

    pageController = CalendarMonthPageController(
      initialPage: controller.pageIndex,
    );

    _isInitialized = true;

    // ⚡ async load，不阻塞 build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(controller.init(isViewCurrent: () => mounted));
    });
  }

  @override
  void dispose() {
    _rollover.dispose();
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: controller, // 🔹 共用 Controller
      child: CalendarTodayScope(
        notifier: _rollover,
        child: Scaffold(
          body: AnimatedBuilder(
            animation: controller,
            child: Expanded(
              child: CalendarDayReadFeedback(
                child: CalendarBody(
                  controllerCalendar: controller,
                  pageController: pageController,
                ),
              ),
            ),
            builder: (context, calendarBody) {
              final month = controller.currentMonth;
              return Column(
                children: [
                  // 🔹 AppBar 只關注 month 與語言，不重建 CalendarBody
                  Builder(
                    builder: (context) {
                      return CalendarAppBar(
                        month: month,
                        firstYear: controller.firstMonthYear,
                        captureMonthScope: () => (
                          changes: Listenable.merge([
                            controller,
                            controller.auth,
                          ]),
                          isCurrent: controller.captureCalendarMemoryScope(),
                        ),
                        onPrevious: () =>
                            _navigateMonth(controller.previousMonth),
                        onNext: () => _navigateMonth(controller.nextMonth),
                        onToday: () => _navigateMonth(controller.goToToday),
                        onAdd: () => onAddEventPressed(
                          context: context,
                          controller: controller,
                          date: calendarCreationDate(
                            controller.currentMonth,
                            DateTime.now(),
                          ),
                          onMonthChanged: () {
                            if (mounted) {
                              pageController.showMonth(controller.pageIndex);
                            }
                          },
                        ),
                        onSharing: () => showDialog<void>(
                          context: context,
                          builder: (_) => CalendarSharingDialog(
                            service: ServiceCalendarSharing(),
                            visibleEvents:
                                controller.visibleMonthSnapshot ?? const [],
                            onSharingChanged: () async {
                              controller.clearAll();
                              await controller.reloadEvents();
                            },
                          ),
                        ),
                        onMonthSelected: (date) => _navigateMonth(
                          () => controller.goToMonth(month: date),
                        ),
                      );
                    },
                  ),
                  // 🔹 CalendarBody 完全不受語言切換與 AppBar rebuild 影響
                  calendarBody!,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _navigateMonth(Future<void> Function() navigate) async {
    await navigate();
    if (mounted) pageController.showMonth(controller.pageIndex);
  }
}
