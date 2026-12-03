import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/record_row_utils.dart';

/// Read-only account-scoped ledger rows and the latest entry defaults.
class RepositoryLocalRecordHistory {
  final LocalDataStore _store;
  RepositoryLocalRecordHistory({LocalDataStore? store})
    : _store = store ?? LocalDataStore.instance;

  Future<List<RecordRow>> accountRows({
    required String owner,
    required String resource,
    required String accountId,
    required String type,
  }) => _store.ledgerScopeRows(
    owner: owner,
    resource: resource,
    accountId: accountId,
    type: type,
  );

  Future<RecordRow?> latestRecord({
    required String owner,
    required String resource,
    required String accountId,
    required String type,
    String? excludedCategory,
  }) async {
    final rows = await accountRows(
      owner: owner,
      resource: resource,
      accountId: accountId,
      type: type,
    );
    RecordRow? latest;
    for (final row in rows) {
      if (excludedCategory != null &&
          row['primary_category'] == excludedCategory) {
        continue;
      }
      if (latest == null || compareRecordRowsNewestFirst(row, latest) < 0) {
        latest = row;
      }
    }
    return latest;
  }
}
