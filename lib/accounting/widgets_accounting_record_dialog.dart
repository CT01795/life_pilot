import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/decimal_input_formatter.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_ledger_amount.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_editor.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<AccountingPreview?> showAccountingRecordDialog(
  BuildContext context,
  AccountingPreview record, {
  bool isNew = false,
  bool proposal = false,
  LedgerQuickEntryTarget? quickEntry,
  String? defaultCurrency,
  String? accountCurrency,
  Future<void> Function(AccountingPreview record)? onSave,
  RouteViewScope? scope,
}) {
  List<String> categories(bool income) => [
    if (!proposal) RecordCategories.reserved,
    ...(income
        ? RecordCategories.accountingIncome
        : RecordCategories.accountingExpense),
  ];
  return showLedgerRecordEditor<AccountingPreview>(
    context,
    initial: (
      positive: record.value > 0,
      // Keep the prefilled value compatible with the decimal parser.
      value: isNew
          ? ''
          : NumberFormat('#,##0.####', 'en_US').format(record.value.abs()),
      description: record.description,
      date: record.date ?? DateTime.now(),
      category: record.primaryCategory,
      secondary: record.secondaryCategory ?? '',
      currency: currencyList.contains(record.currency)
          ? record.currency!
          : (currencyList.contains(defaultCurrency)
                ? defaultCurrency!
                : currencyList.first),
    ),
    points: false,
    accountCurrency: accountCurrency ?? defaultCurrency,
    isNew: isNew,
    proposal: proposal,
    quickEntry: quickEntry,
    categories: categories,
    categoryOnDirectionChange: (positive, category) =>
        category == RecordCategories.reserved ||
            categories(positive).contains(category)
        ? category
        : RecordCategories.uncategorized,
    inputFormatters: const [DecimalInputFormatter()],
    buildDraft: (input) {
      final value = ModelLedgerAmount.accounting(input.value);
      if (value == null) return null;
      return record.copyWith(
        value: input.positive ? value : -value,
        description: input.description,
        currency: input.currency,
        date: input.date,
        primaryCategory: input.category,
        secondaryCategory: input.secondary,
      );
    },
    onSave: onSave,
    scope: scope,
  );
}
