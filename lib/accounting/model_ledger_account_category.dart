import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/value_parser.dart';

final class DuplicateLedgerAccountName implements Exception {
  const DuplicateLedgerAccountName();
}

/// Canonical ledger categories used by the cloud lists and local transfer.
abstract final class ModelLedgerAccountCategory {
  static const visible = [AccountCategory.personal, AccountCategory.project];

  static bool isActive(Map? row) =>
      row != null && parseBoolValue(row['is_valid'], fallback: true);

  static AccountCategory normalize(Object? value) =>
      switch (value?.toString().trim().toLowerCase()) {
        'project' ||
        'group' ||
        '團體' ||
        '团体' ||
        '專案' ||
        '项目' => AccountCategory.project,
        'master' => AccountCategory.master,
        _ => AccountCategory.personal,
      };
}
