import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/repository_cloud_gateway.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RepositoryLedgerAccountIdentity {
  RepositoryLedgerAccountIdentity({RepositoryCloudGateway? gateway})
    : _gateway = gateway ?? RepositoryCloudGateway();

  final RepositoryCloudGateway _gateway;

  Future<void> update({
    required ModelPersonalDataScope scope,
    required bool points,
    required String accountId,
    required String name,
    required AccountCategory category,
    required void Function() assertCurrent,
  }) async {
    assertCurrent();
    if (scope.account.isEmpty ||
        scope.storage == null ||
        name.trim().isEmpty ||
        !ModelLedgerAccountCategory.visible.contains(category)) {
      throw ArgumentError('Invalid ledger account');
    }
    if (scope.storage == DataStorageLocation.local) {
      await LocalDataStore.instance.updateLedgerAccountIdentity(
        owner: scope.account,
        resource: points
            ? TableNames.pointRecordAccount
            : TableNames.accountingAccount,
        id: accountId,
        name: name,
        category: category,
        assertCurrent: assertCurrent,
      );
      return;
    }
    try {
      await _gateway.rpc(
        'update_my_ledger_account_identity',
        params: {
          'p_kind': points ? 'points' : 'accounting',
          'p_account_id': accountId,
          'p_name': name.trim(),
          'p_category': category.name,
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw const DuplicateLedgerAccountName();
      rethrow;
    }
  }
}
