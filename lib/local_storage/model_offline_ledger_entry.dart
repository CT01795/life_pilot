import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/value_parser.dart';

/// Converts local ledger rows to the draft models used by the common editors.
abstract final class ModelOfflineLedgerEntry {
  static bool canEditFromPreview(
    Map<String, dynamic> row, {
    required bool needsCurrency,
  }) =>
      row['description'] is String &&
      row['primary_category'] is String &&
      row['group'] is String &&
      (!needsCurrency || currencyList.contains(row['currency'])) &&
      hasEditAmountAndDate(row, needsCurrency: needsCurrency);

  static bool hasEditAmountAndDate(
    Map<String, dynamic> row, {
    required bool needsCurrency,
  }) {
    final amount = tryParseNumValue(row['value']);
    return amount != null &&
        amount.isFinite &&
        (needsCurrency ||
            (amount % 1 == 0 && tryParseIntValue(row['value']) != null)) &&
        _date(row) != null;
  }

  static AccountingPreview newAccounting(
    Map<String, dynamic>? row, {
    required DateTime date,
    String? defaultCurrency,
  }) => ModelRecordEntryDefaults.accountingDraft(
    date: date,
    description: parseStringValue(row?['description']),
    value: tryParseNumValue(row?['value']),
    currency: parseOptionalStringValue(row?['currency']) ?? defaultCurrency,
    primaryCategory: _category(row),
    secondaryCategory: parseOptionalStringValue(row?['group']),
  );

  static PointRecordPreview newPoints(
    Map<String, dynamic>? row, {
    required DateTime date,
  }) => ModelRecordEntryDefaults.pointDraft(
    date: date,
    description: parseStringValue(row?['description']),
    value: tryParseIntValue(row?['value']),
    primaryCategory: _category(row),
    secondaryCategory: parseOptionalStringValue(row?['group']),
  );

  static AccountingPreview accounting(
    Map<String, dynamic>? row, {
    required DateTime now,
    String? defaultCurrency,
  }) => AccountingPreview(
    description: parseStringValue(row?['description']),
    value: parseNumValue(row?['value'], fallback: -1),
    currency: parseOptionalStringValue(row?['currency']) ?? defaultCurrency,
    exchangeRate: tryParseNumValue(row?['exchange_rate']),
    date: _date(row) ?? now,
    primaryCategory: _category(row),
    secondaryCategory: parseOptionalStringValue(row?['group']),
  );

  static PointRecordPreview points(
    Map<String, dynamic>? row, {
    required DateTime now,
  }) => PointRecordPreview(
    description: parseStringValue(row?['description']),
    value: parseIntValue(row?['value'], fallback: 1),
    date: _date(row) ?? now,
    primaryCategory: _category(row),
    secondaryCategory: parseOptionalStringValue(row?['group']),
  );

  static DateTime? _date(Map? row) =>
      tryParseDateTimeValue(row?['date'], toLocal: true) ??
      tryParseDateTimeValue(row?['created_at'], toLocal: true);

  static String _category(Map? row) => parseStringValue(
    row?['primary_category'],
    fallback: RecordCategories.uncategorized,
  );

  static Map<String, Object?> accountingFields(AccountingPreview draft) => {
    ..._fields(
      draft.description,
      draft.value,
      draft.date!,
      draft.primaryCategory,
      draft.secondaryCategory,
    ),
    'currency': draft.currency,
  };

  static Map<String, Object?> pointsFields(PointRecordPreview draft) => _fields(
    draft.description,
    draft.value,
    draft.date!,
    draft.primaryCategory,
    draft.secondaryCategory,
  );

  static Map<String, Object?> _fields(
    String description,
    num amount,
    DateTime date,
    String category,
    String? group,
  ) => {
    'description': description.trim(),
    'value': amount,
    'date': date.toUtc().toIso8601String(),
    'primary_category': category,
    'group': group?.trim() ?? '',
  };
}
