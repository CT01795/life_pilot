import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:uuid/uuid.dart';
import 'package:life_pilot/utils/text_normalization.dart';

class ServiceEventTransfer {
  /// Keep existing IDs for one's own events. Shared sources have a separate,
  /// stable identity because calendar IDs are only unique within an owner.
  static String calendarMemoryId(EventItem event, String account) {
    final source = normalizeText(event.account);
    if (source.isEmpty || source == normalizeText(account)) return event.id;
    return const Uuid().v5(
      'cb8aa6b3-32ed-4c7f-8f34-01c114a4059a',
      jsonEncode([source, event.id]),
    );
  }

  final String currentAccount;
  final ServiceEvent serviceEvent;

  ServiceEventTransfer({
    required this.currentAccount,
    required this.serviceEvent,
  });

  Future<bool> toggleEventTransferIsAlreadyAdd({
    required EventItem event,
    required String toTableName,
  }) async {
    final now = DateUtils.dateOnly(DateTime.now());

    final existingEvents = await serviceEvent.getEvents(
      tableName: toTableName,
      id: event.id,
      inputUser: currentAccount,
      dateS: now.subtract(Duration(days: 366)),
    );

    if (existingEvents?.any((e) => e.id == event.id) ?? false) return true;

    if (toTableName != TableNames.calendarEvents || event.startDate == null) {
      return false;
    }

    final selectedDate = DateUtils.dateOnly(event.startDate!);
    final eventsOnSelectedDate = await serviceEvent.getEvents(
      tableName: toTableName,
      inputUser: currentAccount,
      dateS: selectedDate,
      dateE: selectedDate,
    );
    return eventsOnSelectedDate?.any(
          (existing) =>
              normalizedTextEquals(existing.account, currentAccount) &&
              normalizedTextEquals(existing.name, event.name) &&
              normalizedTextEquals(existing.country, event.country) &&
              normalizedTextEquals(existing.city, event.city) &&
              normalizedTextEquals(existing.location, event.location) &&
              existing.startDate != null &&
              DateUtils.isSameDay(existing.startDate!, selectedDate),
        ) ??
        false;
  }

  Future<EventItem?> toggleEventTransfer({
    required EventItem event,
    required String fromTableName,
    required String toTableName,
    required bool? isChecked,
    required bool isAlreadyAdded,
    DateTime? selectedDate,
  }) async {
    if (isChecked != true) return null;
    if (fromTableName == TableNames.recommendEvents ||
        fromTableName == TableNames.recommendPlaces) {
      event = event.recommendationCopySource();
    }

    final now = DateUtils.dateOnly(DateTime.now());
    if (fromTableName == TableNames.calendarEvents &&
        toTableName == TableNames.memoryTrace) {
      return _transferCalendarMemory(
        event,
        isAlreadyAdded,
        selectedDate ?? event.startDate ?? now,
      );
    }
    if (!isAlreadyAdded || fromTableName == TableNames.recommendPlaces) {
      return _transferNewEvent(event, toTableName, now, fromTableName);
    }

    final sortedSubEvents = _getValidSubEvents(event, now);

    if (sortedSubEvents.isNotEmpty) {
      return _transferSubEvent(event, sortedSubEvents.first, toTableName, now);
    }

    return _transferFallbackEvent(event, toTableName, now);
  }

  // ----------------------- 私有方法 -----------------------
  DateTime _normalizeDate(DateTime? date, DateTime now) {
    if (date == null) return now;
    return !date.isAfter(now) ? now : date;
  }

  Future<EventItem> _transferCalendarMemory(
    EventItem event,
    bool isAlreadyAdded,
    DateTime selectedDate,
  ) async {
    final memoryEvent = calendarMemorySnapshot(
      event,
      selectedDate,
      currentAccount,
    );
    await serviceEvent.saveEvent(
      currentAccount: currentAccount,
      event: memoryEvent,
      isNew: !isAlreadyAdded,
      tableName: TableNames.memoryTrace,
    );
    return memoryEvent;
  }

  static EventItem calendarMemorySnapshot(
    EventItem event,
    DateTime selectedDate,
    String account,
  ) {
    final memoryDate = DateUtils.dateOnly(selectedDate);
    final subEventsOfDay = event.subEvents
        .where((subEvent) {
          final start = DateUtils.dateOnly(subEvent.startDate ?? memoryDate);
          final end = DateUtils.dateOnly(subEvent.endDate ?? start);
          return !memoryDate.isBefore(start) && !memoryDate.isAfter(end);
        })
        .toList(growable: false);
    return event.copyWith(
      newId: calendarMemoryId(event, account),
      newAccount: account,
      newSubEvents: subEventsOfDay,
    );
  }

  Future<EventItem> _transferNewEvent(
    EventItem event,
    String toTableName,
    DateTime now,
    String fromTableName,
  ) async {
    if (toTableName != TableNames.memoryTrace &&
        event.startDate != null &&
        !event.startDate!.isAfter(now)) {
      event.startDate = now;
    }
    event.account = currentAccount;

    if (fromTableName == TableNames.recommendPlaces) {
      event.id = Uuid().v4();
      event.endDate = null;
    }

    await serviceEvent.saveEvent(
      currentAccount: currentAccount,
      event: event,
      isNew: true,
      tableName: toTableName,
    );
    return event;
  }

  List<EventItem> _getValidSubEvents(EventItem event, DateTime now) {
    final sortedSubEvents = List<EventItem>.from(event.subEvents)
      ..sort((a, b) => a.startDate!.compareTo(b.startDate!));

    sortedSubEvents.removeWhere(
      (subEvent) =>
          !subEvent.startDate!.isAfter(event.startDate!) &&
          (subEvent.endDate == null ||
              !subEvent.endDate!.isAfter(event.startDate!)),
    );

    return sortedSubEvents;
  }

  Future<EventItem> _transferSubEvent(
    EventItem masterEvent,
    EventItem subEvent,
    String toTableName,
    DateTime now,
  ) async {
    final updatedSubEvent = subEvent.copyWith(
      newStartDate: _normalizeDate(subEvent.startDate, now),
      newEndDate: _normalizeDate(subEvent.endDate, now),
      newMasterGraphUrl: subEvent.masterGraphUrl ?? masterEvent.masterGraphUrl,
      newMasterUrl: subEvent.masterUrl ?? masterEvent.masterUrl,
      newCity: subEvent.city.isEmpty ? masterEvent.city : subEvent.city,
      newLocation: subEvent.location.isEmpty
          ? masterEvent.location
          : subEvent.location,
      newUnit: subEvent.unit.isEmpty ? masterEvent.unit : subEvent.unit,
      newAccount: currentAccount,
    );

    await serviceEvent.deleteEvent(
      currentAccount: currentAccount,
      event: updatedSubEvent,
      tableName: toTableName,
    );
    await serviceEvent.saveEvent(
      currentAccount: currentAccount,
      event: updatedSubEvent,
      isNew: true,
      tableName: toTableName,
    );

    return updatedSubEvent;
  }

  Future<EventItem> _transferFallbackEvent(
    EventItem event,
    String toTableName,
    DateTime now,
  ) async {
    event.subEvents = [];
    final updatedEvent = event.copyWith(
      newId: Uuid().v4(),
      newStartDate: _normalizeDate(event.startDate, now),
      newEndDate: _normalizeDate(event.endDate, now),
    )..account = currentAccount;

    await serviceEvent.saveEvent(
      currentAccount: currentAccount,
      event: updatedEvent,
      isNew: true,
      tableName: toTableName,
    );
    return updatedEvent;
  }
}
