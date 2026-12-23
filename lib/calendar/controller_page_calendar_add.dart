import 'dart:async';
import 'package:life_pilot/event/event_date_range.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/event_item_schedule_comparator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/controller_speech_input.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/event_country.dart';
import 'package:life_pilot/utils/event_latln.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/utils/value_parser.dart';
import 'package:uuid/uuid.dart';

class ControllerPageCalendarAdd extends ControllerSpeechInput {
  final bool usesDeviceStorage;

  Future<EventItem> prepareForSave(EventItem event) async =>
      usesDeviceStorage ? event : ClusterItem.getLatLngFromAddressItem(event);

  int _conflictRevision = 0;
  Future<void> Function()? _conflictRetry;
  Future<void> Function()? get conflictRetry => _conflictRetry;

  void invalidateDraftConflictCheck() {
    _conflictRevision++;
    if (_conflictRetry == null) return;
    _conflictRetry = null;
    notifyListeners();
  }

  /// A retry only checks the very same draft. It never submits it.
  Future<List<EventItem>?> checkDraftConflicts(
    EventItem candidate,
    Future<List<EventItem>> Function(DateTime) loadDay, {
    required bool Function() isCurrent,
  }) async {
    if (notifierDisposed || !isCurrent()) return null;
    invalidateDraftConflictCheck();
    final revision = _conflictRevision;
    bool current() =>
        !notifierDisposed && revision == _conflictRevision && isCurrent();
    try {
      final conflicts = await findScheduleConflicts(candidate, loadDay);
      return current() ? conflicts : null;
    } catch (_) {
      if (!current()) return null;
      _conflictRetry = () async {
        if (current()) {
          await checkDraftConflicts(candidate, loadDay, isCurrent: isCurrent);
        }
      };
      notifyListeners();
      return null;
    }
  }

  Future<List<EventItem>> findScheduleConflicts(
    EventItem candidate,
    Future<List<EventItem>> Function(DateTime) loadDay,
  ) async {
    final candidateStartDate = candidate.startDate;
    if (candidateStartDate == null || candidate.isCompleted) return const [];
    final candidateInterval = _eventInterval(candidate);
    if (candidateInterval == null) return const [];

    final dayEvents = await loadDay(candidateStartDate);
    final conflicts = dayEvents
        .where(
          (event) =>
              !event.isCompleted &&
              event.id != candidate.id &&
              _intervalsOverlap(candidateInterval, _eventInterval(event)),
        )
        .toList(growable: false);
    conflicts.sort((left, right) {
      final leftMinutes =
          (left.startTime?.hour ?? 0) * 60 + (left.startTime?.minute ?? 0);
      final rightMinutes =
          (right.startTime?.hour ?? 0) * 60 + (right.startTime?.minute ?? 0);
      return leftMinutes.compareTo(rightMinutes);
    });
    return conflicts;
  }

  ({DateTime start, DateTime end})? _eventInterval(EventItem event) {
    final startDate = event.startDate;
    final startTime = event.startTime;
    if (startDate == null || startTime == null) return null;
    final endDate = event.endDate ?? startDate;
    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
      startTime.hour,
      startTime.minute,
    );
    final endTime = event.endTime;
    final end = endTime != null
        ? DateTime(
            endDate.year,
            endDate.month,
            endDate.day,
            endTime.hour,
            endTime.minute,
          )
        : DateUtils.dateOnly(endDate).isAfter(DateUtils.dateOnly(startDate))
        ? DateUtils.dateOnly(endDate).add(const Duration(days: 1))
        : start.add(const Duration(hours: 1));
    return end.isAfter(start) ? (start: start, end: end) : null;
  }

  bool _intervalsOverlap(
    ({DateTime start, DateTime end}) candidate,
    ({DateTime start, DateTime end})? existing,
  ) {
    return existing != null &&
        candidate.start.isBefore(existing.end) &&
        existing.start.isBefore(candidate.end);
  }

  final ControllerAuth? auth;
  final String? offlineAccount;
  String? get _currentAccount => offlineAccount ?? auth?.currentAccount;
  final String tableName;
  final Uuid uuid = const Uuid();

  EventItem? existingEvent;
  final EventItem? templateEvent;
  final DateTime? initialDate;
  DateTime? startDate;
  DateTime? endDate;
  TimeOfDay? startTime;
  TimeOfDay? endTime;
  String country = 'TW';
  String city = '';
  String location = '';
  String name = '';
  String type = '';
  String description = '';
  List<EventItem> subEvents = [];
  String? masterUrl;
  String? account = '';
  CalendarRepeatRule repeatOptions = CalendarRepeatRule.once;
  List<CalendarReminderOption> reminderOptions = const [
    CalendarReminderOption.dayBefore8am,
  ];
  DateTime? reminderTime;

  // --- 控制器管理 ---
  final Map<String, TextEditingController> controllerMap = {};
  VoidCallback? onContentChanged;

  ControllerPageCalendarAdd({
    this.auth,
    this.offlineAccount,
    required this.tableName,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
    super.serviceSpeech,
  }) : usesDeviceStorage =
           offlineAccount != null ||
           auth?.preferredStorage == DataStorageLocation.local,
       super(
         offlineOnly:
             offlineAccount != null ||
             auth?.preferredStorage == DataStorageLocation.local,
       ) {
    _init();
  }

  // 初始化欄位與控制器
  void _init() {
    final now = DateTime.now();
    final e = existingEvent ?? templateEvent;
    masterUrl = e?.masterUrl;
    startDate = e?.startDate ?? initialDate ?? now;
    endDate = e?.endDate ?? startDate;
    startTime = e?.startTime ?? TimeOfDay.fromDateTime(now);
    endTime = e?.endTime;
    country = EventCountry.normalize(e?.country);
    city = parseStringValue(e?.city);
    location = parseStringValue(e?.location);
    name = parseStringValue(e?.name);
    type = parseStringValue(e?.type);
    description = parseStringValue(e?.description);
    // The editor can change a child's dates and fields before committing.
    // Never mutate the snapshot read by the open day or month grid.
    subEvents = e?.subEvents.map((sub) => sub.copyWith()).toList() ?? [];
    account = e?.account ?? _currentAccount;
    reminderOptions =
        e?.reminderOptions ?? const [CalendarReminderOption.dayBefore8am];
    repeatOptions = e?.repeatOptions ?? CalendarRepeatRule.once;
    final fields = {
      EventFields.country: country,
      EventFields.city: city,
      EventFields.location: location,
      EventFields.name: name,
      EventFields.type: type,
      EventFields.description: description,
      EventFields.masterUrl: masterUrl ?? '',
    };

    for (final entry in fields.entries) {
      initController(
        key: entry.key,
        initialValue: parseStringValue(entry.value),
      );
    }

    // ✅ 初始化子事件控制器
    for (int i = 0; i < subEvents.length; i++) {
      final sub = subEvents[i];
      final subFields = {
        EventFields.country: sub.country,
        EventFields.city: sub.city,
        EventFields.location: sub.location,
        EventFields.name: sub.name,
        EventFields.type: sub.type,
        EventFields.description: sub.description,
        EventFields.masterUrl: sub.masterUrl ?? '',
      };

      for (final entry in subFields.entries) {
        initController(
          key: '${entry.key}_sub_${sub.id}',
          initialValue: parseStringValue(entry.value).isEmpty
              ? ''
              : parseStringValue(entry.value),
        );
      }
    }
  }

  // 建立或取得控制器
  TextEditingController initController({
    required String key,
    required String initialValue,
  }) {
    return controllerMap.putIfAbsent(
      key,
      () => TextEditingController(text: initialValue),
    );
  }

  TextEditingController getController({required String key}) {
    return controllerMap[key] ?? initController(key: key, initialValue: '');
  }

  // 更新欄位（主事件 / 子事件）
  void updateField(String key, String value, bool check) {
    final controller = controllerMap[key];
    if (controller != null && controller.text != value) {
      controller.text = value;
    }
    // ✅ 判斷是否是 subEvent 欄位
    if (key.contains('_sub_')) {
      final parts = key.split('_sub_');
      if (parts.length == 2) {
        final field = parts[0];
        final nowId = parts[1];
        final sub = subEvents.firstWhere(
          (e) => e.id == nowId,
          orElse: () => EventItem(id: nowId),
        );
        _updateSubEvent(key, sub, field, value, check);
        onContentChanged?.call();
        return;
      }
    }
    _updateMainField(key, value, check);
    onContentChanged?.call();
  }

  void _updateMainField(String key, String value, bool check) {
    switch (key) {
      case EventFields.country:
        country = value;
        break;
      case EventFields.city:
        city = value;
        break;
      case EventFields.location:
        location = value;
        break;
      case EventFields.name:
        name = value;
        break;
      case EventFields.type:
        type = value;
        break;
      case EventFields.description:
        description = value;
        break;
      case EventFields.masterUrl:
        masterUrl = value;
        break;
    }
  }

  void _updateSubEvent(
    String mapKey,
    EventItem sub,
    String key,
    String value,
    bool check,
  ) {
    switch (key) {
      case EventFields.country:
        sub.country = value;
        break;
      case EventFields.city:
        sub.city = value;
        break;
      case EventFields.location:
        sub.location = value;
        break;
      case EventFields.name:
        sub.name = value;
        break;
      case EventFields.type:
        sub.type = value;
        break;
      case EventFields.description:
        sub.description = value;
        break;
      case EventFields.masterUrl:
        sub.masterUrl = value;
        break;
    }
  }

  // 將目前表單內容轉換為 EventItem
  EventItem toEventItem() {
    final addressUnchanged =
        existingEvent != null &&
        existingEvent!.country.trim() == country.trim() &&
        existingEvent!.city.trim() == city.trim() &&
        existingEvent!.location.trim() == location.trim();
    // ✅ 先更新 subEvents 的內容
    final sortedSubs = List<EventItem>.from(subEvents)
      ..sort(EventItemScheduleComparator.compare);
    //subEvents.sort(_compareEvents);

    final updatedSubs = sortedSubs.map((sub) {
      String getText(String field) {
        String? tmpValue = controllerMap['${field}_sub_${sub.id}']?.text;
        return tmpValue == null || tmpValue.isEmpty ? '' : tmpValue;
      }

      final subCountry = EventCountry.normalize(getText(EventFields.country));
      final subCity = getText(EventFields.city);
      final subLocation = getText(EventFields.location);
      final subAddressUnchanged =
          sub.country.trim() == subCountry &&
          sub.city.trim() == subCity.trim() &&
          sub.location.trim() == subLocation.trim();
      return sub.copyWith(
          newSubEvents: [],
          newMasterUrl: getText(EventFields.masterUrl),
          newCountry: subCountry,
          newCity: subCity,
          newLocation: subLocation,
          newName: getText(EventFields.name),
          newType: getText(EventFields.type),
          newDescription: getText(EventFields.description),
          newAccount: _currentAccount,
          newRepeatOptions: existingEvent?.repeatOptions ?? repeatOptions,
          newReminderOptions: existingEvent?.reminderOptions ?? reminderOptions,
        )
        ..mapLat = subAddressUnchanged ? sub.mapLat : null
        ..mapLng = subAddressUnchanged ? sub.mapLng : null;
    }).toList();

    // ✅ 再組主事件
    return EventItem(id: existingEvent?.id ?? uuid.v4(), subEvents: updatedSubs)
      ..masterUrl = masterUrl
      ..startDate = startDate
      ..endDate = endDate
      ..startTime = startTime
      ..endTime = endTime
      ..country = EventCountry.normalize(country)
      ..city = city
      ..location = location
      ..name = name
      ..type = type
      ..description = description
      ..account = _currentAccount
      ..repeatOptions = existingEvent?.repeatOptions ?? repeatOptions
      ..reminderOptions = existingEvent?.reminderOptions ?? reminderOptions
      ..mapLat = addressUnchanged ? existingEvent?.mapLat : null
      ..mapLng = addressUnchanged ? existingEvent?.mapLng : null;
  }

  void addSubEvent() {
    final newSub = EventItem(id: uuid.v4())
      ..startDate = startDate
      ..endDate = endDate
      ..startTime = startTime
      ..endTime = endTime
      ..city = city
      ..location = location;

    subEvents.add(newSub);

    _initSubControllers(newSub);

    onContentChanged?.call();
    notifyListeners();
  }

  void _initSubControllers(EventItem newSub) {
    // ✅ 初始化該子事件的控制器
    final subFields = {
      EventFields.city: newSub.city,
      EventFields.location: newSub.location,
      EventFields.name: newSub.name,
      EventFields.type: newSub.type,
      EventFields.description: newSub.description,
      EventFields.masterUrl: newSub.masterUrl ?? '',
    };
    subFields.forEach((key, value) {
      initController(key: '${key}_sub_${newSub.id}', initialValue: value);
    });
  }

  Future<void> removeSubEvent(int index) async {
    final removed = subEvents.removeAt(index);

    // 🔥 清掉該 sub 的 controller
    controllerMap.removeWhere((key, controller) {
      final shouldRemove = key.contains('_sub_${removed.id}');
      if (shouldRemove) controller.dispose();
      return shouldRemove;
    });
    onContentChanged?.call();
    notifyListeners();
  }

  void setDate(DateTime picked, {required bool isStart, int? index}) {
    if (index == null) {
      isStart ? startDate = picked : endDate = picked;
    } else {
      isStart
          ? subEvents[index].startDate = picked
          : subEvents[index].endDate = picked;
    }
    onContentChanged?.call();
    notifyListeners();
  }

  bool hasInvalidDateRange({int? index}) => index == null
      ? eventEndBeforeStart(startDate, endDate)
      : eventEndBeforeStart(
          subEvents[index].startDate,
          subEvents[index].endDate,
        );

  bool get hasInvalidDates =>
      hasInvalidDateRange() ||
      subEvents.any(
        (event) => eventEndBeforeStart(event.startDate, event.endDate),
      );

  void setTime(TimeOfDay picked, {required bool isStart, int? index}) {
    if (index == null) {
      isStart ? startTime = picked : endTime = picked;
      if (startDate == endDate &&
          startTime != null &&
          endTime != null &&
          startTime!.isAfter(endTime!)) {
        endTime = startTime;
      }
    } else {
      isStart
          ? subEvents[index].startTime = picked
          : subEvents[index].endTime = picked;

      if (subEvents[index].startDate == subEvents[index].endDate &&
          subEvents[index].startTime != null &&
          subEvents[index].endTime != null &&
          subEvents[index].startTime!.isAfter(subEvents[index].endTime!)) {
        subEvents[index].endTime = subEvents[index].startTime;
      }
    }
    onContentChanged?.call();
    notifyListeners();
  }

  @override
  void dispose() {
    for (var c in controllerMap.values) {
      c.dispose();
    }
    super.dispose();
  }
}
