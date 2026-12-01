import 'dart:math';

import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:uuid/uuid.dart';

/// An editor is permanently bound to its original unlocked user and cannot
/// begin or finish a transaction on behalf of the next unlocked user.
final class ControllerOfflineRecords {
  ControllerOfflineRecords(this.access, this.profile, {LocalDataStore? store})
    : _store = store ?? LocalDataStore.instance;

  final ControllerOfflineAccess access;
  final OfflineProfile profile;
  final LocalDataStore _store;
  static const pageSize = 40;

  void _ensureCurrent() => access.assertActive(profile);

  Future<List<Map<String, dynamic>>> read(
    OfflineRecordKind kind, {
    String? parentId,
    int offset = 0,
  }) async {
    await access.confirmActive(profile);
    if (kind.isEntry && (parentId == null || parentId.isEmpty)) {
      throw ArgumentError('offline_entry_account_required');
    }
    final result = await _store.readOfflineMatchingPage(
      profile: profile,
      resource: kind.resource,
      matches: (row) =>
          (!kind.isLedger || row['is_valid'] != false) &&
          (!kind.isEntry || row['account_id'] == parentId),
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
          (await _row(kind.parent!, parentId))?['is_valid'] != true ||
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
        'category': RecordCategories.uncategorized,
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
    );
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
    if (kind.isLedger) ...{'category', 'is_valid'},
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
