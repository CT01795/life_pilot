import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';

/// Resolves event-linked local accounts without UI or authentication state.
/// Prefer a direct account ID; otherwise use the newest eligible linked detail.
class RepositoryLocalEventAccount {
  final LocalDataStore _store;
  RepositoryLocalEventAccount({LocalDataStore? store})
    : _store = store ?? LocalDataStore.instance;

  Future<Map<String, dynamic>?> findOffline({
    required OfflineProfile profile,
    required String eventId,
    required String accountResource,
    required String detailResource,
  }) async {
    profile.requireResource(accountResource);
    profile.requireResource(detailResource);
    Future<Map<String, dynamic>?> read(String id) => _store.readOnlyRow(
      owner: profile.account,
      resource: accountResource,
      id: id,
    );

    // New accounts use the event ID, like cloud accounts. Older accounts
    // keep their IDs and remain discoverable through the offline detail index.
    final direct = await read(eventId);
    if (ModelLedgerAccountCategory.isActive(direct)) return direct;
    final accountIds = await _store.readOfflineEventLedgerIds(
      profile: profile,
      resource: detailResource,
      eventId: eventId,
    );
    for (final id in accountIds) {
      if (id == eventId) continue;
      final account = await read(id);
      if (ModelLedgerAccountCategory.isActive(account)) return account;
    }
    return null;
  }

  Future<Map<String, dynamic>?> find({
    required String owner,
    required String eventId,
    required String accountResource,
    required String detailResource,
  }) async {
    final direct = await _store.readOnlyRow(
      owner: owner,
      resource: accountResource,
      id: eventId,
    );
    bool valid(Map<String, dynamic>? row, String id) =>
        row != null &&
        row[Fields.isValid] == true &&
        parseStringValue(row[Fields.id]) == id;
    if (valid(direct, eventId)) return direct;

    final details = await _store.readOnlyMatchingRows(
      owner: owner,
      resource: detailResource,
      matches: (row) => parseStringValue(row['event_id']) == eventId,
      cacheScope: eventId,
    );
    for (final accountId in rankLinkedLedgerAccountIds(details)) {
      if (accountId == eventId) continue;
      final linked = await _store.readOnlyRow(
        owner: owner,
        resource: accountResource,
        id: accountId,
      );
      if (valid(linked, accountId)) return linked;
    }
    return null;
  }
}
