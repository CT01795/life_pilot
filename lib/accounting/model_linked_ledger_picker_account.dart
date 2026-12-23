import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/utils/enum.dart';

/// Only presentation fields already present in the account option.
class LinkedLedgerPickerAccount {
  LinkedLedgerPickerAccount({
    required this.name,
    required String category,
    this.currency,
    this.isShared = false,
  }) : category = ModelLedgerAccountCategory.normalize(category);

  final String name;
  final AccountCategory category;
  final String? currency;
  final bool isShared;
}
