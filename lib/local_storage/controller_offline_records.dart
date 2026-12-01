import 'dart:math';

import 'package:flutter/foundation.dart' show compute, Uint8List;
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/event_date_range.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/service_event_transfer.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/local_storage/repository_local_record_history.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/graph.dart';
import 'package:uuid/uuid.dart';

/// An editor is permanently bound to its original unlocked user and cannot
/// begin or finish a transaction on behalf of the next unlocked user.
final class ControllerOfflineRecords {
  ControllerOfflineRecords(this.access, this.profile, {LocalDataStore? store})
    : _store = store ?? access.profiles.store;

  final ControllerOfflineAccess access;
  final OfflineProfile profile;
  final LocalDataStore _store;
  static const pageSize = 40;

  void _ensureCurrent() => access.assertActive(profile);
  static bool _usableLedger(Map? row) => ModelLedgerAccountCategory.isActive(row);

  Future<List<Map<String, dynamic>>> read(
    OfflineRecordKind kind, {
    String? parentId,
    int offset = 0,
    ModelOfflineMemorySearch? memorySearch,
    AccountCategory? accountCategory,
  }) async {
    await access.confirmActive(profile);
    if (kind.isEntry && (parentId == null || parentId.isEmpty)) {
      throw ArgumentError('offline_entry_account_required');
    }
    final result = await _store.readOfflineMatchingPage(
      profile: profile,
      resource: kind.resource,
      matches: (row) =>
          (!kind.isLedger || _usableLedger(row)) &&
          (accountCategory == null ||
              ModelLedgerAccountCategory.normalize(row['category']) == accountCategory) &&
          (!kind.isEntry || row['account_id'] == parentId) &&
          (memorySearch?.matchesDates(row) ?? true),
      matchesSearch: memorySearch?.hasKeywords == true
          ? memorySearch!.matchesKeywords
          : null,
      offset: offset,
      limit: pageSize + 1,
    );
    await access.confirmActive(profile);
    return result;
  }

  Future<void> save(
    OfflineRecordKind kind,
    Map<String, Object?> fields, {
    String? id,
    String? parentId,
  }) async {
    _ensureCurrent();
    final previous = id == null ? null : await _row(kind, id);
    if (id != null && previous == null) {
      throw StateError('offline_record_missing');
    }
    if (kind.isEntry) {
      if (parentId == null ||
          !_usableLedger(await _row(kind.parent!, parentId)) ||
          (previous != null && previous['account_id'] != parentId)) {
        throw StateError('offline_entry_account_required');
      }
    }
    await access.confirmActive(profile);
    final recordId = id ?? const Uuid().v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      if (kind.isEvent) ...{'account': profile.account, 'is_completed': false},
      if (kind.isLedger) ...{
        'created_by': profile.account,
        'category': AccountCategory.personal.name,
        'is_valid': true,
        kind == OfflineRecordKind.accounting ? 'balance' : 'points': 0,
      },
      if (kind.isEntry) ...{
        'account_id': parentId,
        'type': kind == OfflineRecordKind.accountingEntry
            ? 'balance'
            : 'points',
        'primary_category': RecordCategories.uncategorized,
        'group': '',
      },
      if (kind.isQuestion) ...{
        'owner_id': profile.userId,
        'level': 1,
        'is_active': true,
        if (kind != OfflineRecordKind.social)
          'rand_key': Random.secure().nextDouble(),
      },
      'created_at': now,
      ...?previous,
      for (final entry in fields.entries)
        if (_fields(kind).contains(entry.key)) entry.key: entry.value,
      if (kind.isLedger)
        'category': ModelLedgerAccountCategory.normalize(
          fields.containsKey('category') ? fields['category'] : previous?['category'],
        ).name,
      'id': recordId,
    };
    await _store.putOffline(
      profile: profile,
      resource: kind.resource,
      id: recordId,
      data: values,
      syncState: previous == null
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: _ensureCurrent,
      expectedExisting: id != null,
    );
  }

  Future<Map<String, dynamic>?> ledgerEntryDraft(
    OfflineRecordKind kind, {
    required String accountId,
    String? id,
  }) async {
    final parent = kind.parent;
    if (parent == null) throw ArgumentError('offline_entry_account_required');
    await access.confirmActive(profile);
    if (!_usableLedger(await _row(parent, accountId))) {
      throw StateError('offline_entry_account_required');
    }
    if (id != null) return readDetail(kind, id, parentId: accountId);
    final row = await RepositoryLocalRecordHistory(store: _store).latestRecord(
      owner: profile.account,
      resource: kind.resource,
      accountId: accountId,
      type: kind == OfflineRecordKind.accountingEntry ? 'balance' : 'points',
      excludedCategory: RecordCategories.reserved,
    );
    await access.confirmActive(profile);
    if (row == null) return null;
    // Use the last direction, category and currency, but start with a fresh
    // date and blank description like the online manual entry.
    return {
      for (final key in ['value', 'currency', 'primary_category', 'group'])
        if (row.containsKey(key)) key: row[key],
    };
  }

  Future<Uint8List?> readLedgerImage(
    OfflineRecordKind kind,
    String id, {
    required bool thumbnail,
  }) async {
    if (!kind.isLedger) throw ArgumentError('offline_entry_account_required');
    final row = await readDetail(kind, id);
    if (!_usableLedger(row)) return null;
    final value = row[thumbnail ? 'thumbnail_base64' : 'master_graph_url'];
    if (value is! String || value.isEmpty || value.startsWith('http')) {
      return null;
    }
    final encoded = value.startsWith('data:') ? value.split(',').last : value;
    final bytes = await compute(decodeBase64InIsolate, encoded);
    await access.confirmActive(profile);
    return bytes;
  }

  Future<void> saveLedgerImage(
    OfflineRecordKind kind,
    String id,
    Uint8List bytes,
  ) async {
    if (!kind.isLedger) throw ArgumentError('offline_entry_account_required');
    await access.confirmActive(profile);
    final fields = await RepositoryAccountImage.imageFields(bytes);
    if (!_usableLedger(await _row(kind, id))) {
      throw StateError('offline_entry_account_required');
    }
    await save(kind, fields, id: id);
  }

  Future<Map<String, dynamic>> readDetail(
    OfflineRecordKind kind,
    String id, {
    String? parentId,
  }) async {
    await access.confirmActive(profile);
    final detail = await _row(kind, id);
    await access.confirmActive(profile);
    if (detail == null ||
        (kind.isEntry &&
            (parentId == null || detail['account_id'] != parentId))) {
      throw StateError('offline_record_missing');
    }
    return detail;
  }

  Future<List<EventItem>> readCalendarWindow(
    DateTime start,
    DateTime end,
  ) async {
    await access.confirmActive(profile);
    final rows = await _store.calendarRowsInRange(
      owner: profile.account,
      resource: TableNames.calendarEvents,
      start: start,
      end: DateTime(end.year, end.month, end.day + 1),
      includeCompleted: true,
    );
    await access.confirmActive(profile);
    return [
      for (final row in rows) EventItem.fromJson(json: row),
    ].where((event) => event.startDate != null).toList(growable: false);
  }

  Future<void> saveCalendarEvent(EventItem event, {required bool isNew}) async {
    await access.confirmActive(profile);
    final previous = await _row(OfflineRecordKind.calendar, event.id);
    if ((isNew && previous != null) ||
        (!isNew && previous == null) ||
        event.startDate == null ||
        event.name.trim().isEmpty) {
      throw StateError('offline_calendar_event_invalid');
    }
    final serialized = event.toJson();
    await _store.putOffline(
      profile: profile,
      resource: TableNames.calendarEvents,
      id: event.id,
      data: {
        if (isNew) ...serialized,
        ...?previous,
        if (!isNew)
          for (final field in const [
            EventFields.name,
            EventFields.country,
            EventFields.city,
            EventFields.location,
            EventFields.type,
            EventFields.description,
            EventFields.masterUrl,
            EventFields.startDate,
            EventFields.endDate,
            EventFields.startTime,
            EventFields.endTime,
            EventFields.subEvents,
            EventFields.mapLat,
            EventFields.mapLng,
          ])
            field: serialized[field],
        Fields.id: event.id,
        Fields.account: profile.account,
        Fields.createdAt:
            previous?[Fields.createdAt] ??
            DateTime.now().toUtc().toIso8601String(),
      },
      syncState: isNew
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: _ensureCurrent,
      expectedExisting: !isNew,
    );
  }

  Future<bool> hasCalendarMemory(String id) async {
    await access.confirmActive(profile);
    final memory = await _row(OfflineRecordKind.memories, id);
    await access.confirmActive(profile);
    return memory != null;
  }

  Future<void> saveMemory(EventItem item, {required bool isNew}) async {
    await access.confirmActive(profile);
    if (item.name.trim().isEmpty) {
      throw const EventSaveException(EventSaveError.missingName);
    }
    final previous = isNew
        ? null
        : await _row(OfflineRecordKind.memories, item.id);
    if (!isNew && previous == null) throw StateError('offline_record_missing');
    normalizeSavedEventDates(item);
    await _store.putOffline(
      profile: profile,
      resource: OfflineRecordKind.memories.resource,
      id: item.id,
      data: {
        ...?previous,
        ...item.toJson(),
        Fields.account: profile.account,
        Fields.createdAt:
            previous?[Fields.createdAt] ??
            DateTime.now().toUtc().toIso8601String(),
        'is_completed': previous?['is_completed'] ?? false,
      },
      syncState: isNew
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: _ensureCurrent,
      expectedExisting: !isNew,
    );
  }

  Future<void> addCalendarMemory(
    String id,
    DateTime day, {
    required bool replaceExisting,
  }) async {
    await access.confirmActive(profile);
    final source = await _row(OfflineRecordKind.calendar, id);
    if (source == null) throw StateError('offline_record_missing');
    final previous = replaceExisting
        ? await _row(OfflineRecordKind.memories, id)
        : null;
    final event = ServiceEventTransfer.calendarMemorySnapshot(
      EventItem.fromJson(json: source),
      day,
      profile.account,
    );
    await _store.putOffline(
      profile: profile,
      resource: OfflineRecordKind.memories.resource,
      id: id,
      data: {
        ...?previous,
        ...event.toJson(),
        Fields.createdAt:
            previous?[Fields.createdAt] ??
            DateTime.now().toUtc().toIso8601String(),
        'is_completed': false,
      },
      syncState: replaceExisting
          ? LocalSyncState.modifiedLocally
          : LocalSyncState.localOnly,
      assertActive: _ensureCurrent,
      expectedExisting: replaceExisting,
    );
  }

  Future<void> delete(OfflineRecordKind kind, String id) async {
    _ensureCurrent();
    if (kind.isLedger) {
      await save(kind, {'is_valid': false}, id: id);
      return;
    }
    await _store.deleteOffline(
      profile: profile,
      resource: kind.resource,
      id: id,
      assertActive: _ensureCurrent,
    );
  }

  Future<Map<String, dynamic>?> _row(OfflineRecordKind kind, String id) =>
      _store.readOnlyRow(
        owner: profile.account,
        resource: kind.resource,
        id: id,
      );

  static Set<String> _fields(OfflineRecordKind kind) => {
    kind.title,
    if (kind.isEvent) ...{
      'description',
      'location',
      'start_date',
      'end_date',
      'start_time',
      'end_time',
      'is_completed',
    },
    if (kind.isLedger) ...{
      'category',
      'is_valid',
      'master_graph_url',
      'thumbnail_base64',
    },
    if (kind.isEntry) ...{'date', 'value', 'primary_category', 'group'},
    if (kind.needsCurrency) kind.isLedger ? 'main_currency' : 'currency',
    if (kind.isQuestion) 'level',
    if (kind.isQuestion && kind != OfflineRecordKind.social) ...{
      'answer',
      'group',
    },
    if (kind == OfflineRecordKind.grammar) 'options',
    if (kind == OfflineRecordKind.social) ...{'scene', 'category', 'choices'},
  };
}
