import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/value_parser.dart';

final class DuplicateLedgerAccountName implements Exception {
  const DuplicateLedgerAccountName();
}

/// Canonical ledger categories used by the cloud lists and local transfer.
abstract final class ModelLedgerAccountCategory {
  static bool matchesIdentityFilter({
    required String name,
    required AccountCategory category,
    required AccountCategory visibleCategory,
    required String search,
    bool cloud = false,
  }) {
    if (category != visibleCategory) return false;
    final keyword = search.trim().toLowerCase();
    // Leave SQL LIKE patterns to the authoritative cloud reread.
    return (cloud && RegExp(r'[%_\\]').hasMatch(keyword)) ||
        name.trim().toLowerCase().contains(keyword);
  }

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
