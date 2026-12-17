import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/utils/const.dart';

// -------------------- DateTime Compare --------------------
class DateTimeCompare {
  // 是否同一天且給定時間在另一時間之後
  static bool isSameDayFutureTime(DateTime? a, TimeOfDay? time, DateTime? b) {
    if (a == null || b == null) return false;
    if (a.year != b.year || a.month != b.month || a.day != b.day) return false;
    if (time == null) return true;
    return time.hour > b.hour ||
        (time.hour == b.hour && time.minute >= b.minute - 5); // 提前 5 分鐘視為相同
  }

  static bool isSameTime(TimeOfDay? a, TimeOfDay? b) {
    if (a == null || b == null) return true;
    return a.hour == b.hour && a.minute == b.minute;
  }

  static bool isSameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return true;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static bool isSameYear(DateTime? a, DateTime? b) {
    if (a == null || b == null) return true;
    return a.year == b.year;
  }

  static bool isCurrentMonth(DateTime currentMonth) {
    final now = DateTime.now();
    return currentMonth.year == now.year && currentMonth.month == now.month;
  }
}

// -------------------- DateTime Formatter --------------------
class DateTimeFormatter {
  static String formatEventDateTime(dynamic event, String type) {
    final bool isStart = type == CalendarMisc.startToS;
    if (!isStart) {
      // End 處理：檢查與 start 是否同日
      return _formatEnd(event);
    }

    bool hasTime = event.startTime != null;
    bool sameYear = DateTimeCompare.isSameYear(event.startDate, DateTime.now());
    final format = hasTime
        ? (sameYear ? DateFormats.mmddHHmm : DateFormats.yyyyMMddHHmm)
        : (sameYear ? DateFormats.mmdd : DateFormats.yyyyMMdd);
    final dateTime = getDateTime(event.startDate, event.startTime);
    return DateFormat(format).format(dateTime);
  }

  // -------------------- END --------------------
  static String _formatEnd(dynamic event) {
    final startDate = event.startDate;
    final endDate = event.endDate;
    final startTime = event.startTime;
    final endTime = event.endTime;

    // 同一天 & 同時間 → 無需顯示
    if (DateTimeCompare.isSameDay(startDate, endDate) &&
        DateTimeCompare.isSameTime(startTime, endTime)) {
      return '';
    }

    // 若 endTime 存在 → 加上時間，否則只顯示日期
    String format;
    if (DateTimeCompare.isSameDay(startDate, endDate)) {
      // 同一天
      format = endTime == null ? '' : DateFormats.hhmm;
    } else if (DateTimeCompare.isSameYear(startDate, endDate)) {
      // 同一年
      format = endTime == null ? DateFormats.mmdd : DateFormats.mmddHHmm;
    } else {
      // 不同年
      format = endTime == null
          ? DateFormats.yyyyMMdd
          : DateFormats.yyyyMMddHHmm;
    }

    if (format.isEmpty) return '';

    final dateTime = getDateTime(endDate, endTime);
    return ' - ${DateFormat(format).format(dateTime)}';
  }

  static String? formatDateRange(DateTime now, String dateRange) {
    String tmpDate = dateRange.split(" ")[0];
    if (tmpDate.length < 10) {
      tmpDate = '${now.year}/$tmpDate';
    }
    List<String> tmpDateElement = tmpDate.split("/");
    if (tmpDateElement.length < 3) {
      return null;
    } else {
      return '${tmpDateElement[0]}-${tmpDateElement[1].padLeft(2, '0')}-${tmpDateElement[2].padLeft(2, '0')}';
    }
  }

  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime monthOnly(DateTime date) {
    return DateTime(date.year, date.month, 1);
  }

  static DateTime getDateTime(DateTime? dt, TimeOfDay? td) {
    final now = DateTime.now();
    if (dt == null && td == null) {
      return now;
    } else if (dt != null && td == null) {
      return dt;
    } else if (dt == null && td != null) {
      return DateTime(now.year, now.month, now.day, td.hour, td.minute);
    } else {
      return DateTime(dt!.year, dt.month, dt.day, td!.hour, td.minute);
    }
  }
}
