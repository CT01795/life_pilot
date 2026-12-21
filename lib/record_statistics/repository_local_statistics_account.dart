import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/utils/const.dart';

final class StatisticsAccountUnavailable implements Exception {
  const StatisticsAccountUnavailable();
}

/// Shared by signed-in device storage and the PIN workspace. Session and
/// resource authorization remain the caller's responsibility.
abstract final class RepositoryLocalStatisticsAccount {
  static Future<bool> confirmActive(
    LocalDataStore store, {
    required String owner,
    required String accountId,
    required RecordStatisticsKind kind,
    required bool Function() shouldContinue,
  }) async {
    if (!shouldContinue()) return false;
    final row = await store.readOnlyRow(
      owner: owner,
      resource: kind == RecordStatisticsKind.points
          ? TableNames.pointRecordAccount
          : TableNames.accountingAccount,
      id: accountId,
    );
    if (!shouldContinue()) return false;
    if (!ModelLedgerAccountCategory.isActive(row)) {
      throw const StatisticsAccountUnavailable();
    }
    return true;
  }
}
