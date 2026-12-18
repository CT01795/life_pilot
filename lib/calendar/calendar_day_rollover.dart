import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_pilot/utils/date_time.dart';

/// Watches the local day only while a calendar view is mounted.
final class CalendarDayRollover extends ValueNotifier<DateTime>
    with WidgetsBindingObserver {
  CalendarDayRollover(this.onDayChanged, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(DateTimeFormatter.dateOnly((now ?? DateTime.now)())) {
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  final VoidCallback onDayChanged;
  final DateTime Function() _now;
  Timer? _timer;

  void _schedule() {
    _timer?.cancel();
    final now = _now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(next.difference(now), _check);
  }

  void _check() {
    final day = DateTimeFormatter.dateOnly(_now());
    if (value != day) {
      value = day;
      onDayChanged();
    }
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Only the date labels and header depend on this signal, not month reads.
class CalendarTodayScope extends InheritedNotifier<ValueNotifier<DateTime>> {
  const CalendarTodayScope({
    super.key,
    required super.notifier,
    required super.child,
  });

  static DateTime of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<CalendarTodayScope>()
          ?.notifier
          ?.value ??
      DateTimeFormatter.dateOnly(DateTime.now());
}
