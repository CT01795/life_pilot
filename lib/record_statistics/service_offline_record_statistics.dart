import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/utils/const.dart';

/// Locked to a single device profile; never resolves a cloud session.
class ServiceOfflineRecordStatistics {
  const ServiceOfflineRecordStatistics(this.access, this.profile);

  final ControllerOfflineAccess access;
  final OfflineProfile profile;
  bool get isActive => identical(access.active, profile);

  Future<ModelRecordStatistics?> read({
    required String accountId,
    required RecordStatisticsKind kind,
    required DateTime now,
    required bool history,
    required bool Function() shouldContinue,
    String? currency,
  }) async {
    await access.confirmActive(profile);
    if (!shouldContinue()) return null;
    final points = kind == RecordStatisticsKind.points;
    if (points) profile.requireResource(TableNames.pointRecordDetail);
    final store = access.profiles.store;
    final account = await store.readOnlyRow(
      owner: profile.account,
      resource: points
          ? TableNames.pointRecordAccount
          : TableNames.accountingAccount,
      id: accountId,
    );
    if (account == null || account['is_valid'] == false) {
      throw StateError('offline_entry_account_required');
    }
    if (!shouldContinue()) return null;
    final result = await store.ledgerStatistics(
      owner: profile.account,
      resource: points
          ? TableNames.pointRecordDetail
          : TableNames.accountingDetail,
      accountId: accountId,
      currency: currency,
      now: now,
      history: history,
      shouldContinue: shouldContinue,
    );
    await access.confirmActive(profile);
    if (!shouldContinue()) return null;
    return ModelRecordStatistics.fromRows(
      result.rows,
      now: now,
      totalOverride: result.total,
    );
  }
}
