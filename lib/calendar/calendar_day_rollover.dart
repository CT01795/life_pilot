import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_pilot/utils/date_time.dart';

/// Watches the local day only while a calendar view is mounted.
final class CalendarDayRollover with WidgetsBindingObserver {
  CalendarDayRollover(this.onDayChanged) {
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  final VoidCallback onDayChanged;
  DateTime _day = DateTimeFormatter.dateOnly(DateTime.now());
  Timer? _timer;

  void _schedule() {
    _timer?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(next.difference(now), _check);
  }

  void _check() {
    final day = DateTimeFormatter.dateOnly(DateTime.now());
    if (_day != day) {
      _day = day;
      onDayChanged();
    }
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
