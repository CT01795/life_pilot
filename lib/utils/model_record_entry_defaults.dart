import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';

/// The destination is valid, but its most recent entry could not be read.
class ManualEntryDefaultsUnavailable implements Exception {
  const ManualEntryDefaultsUnavailable();
}

/// Reading defaults stopped because the authenticated account changed.
class ManualEntryDefaultsScopeChanged implements Exception {
  const ManualEntryDefaultsScopeChanged();
}

/// Pure defaults policy. Callers own record selection, IO and UI state.
class ModelRecordEntryDefaults {
  static AccountingPreview homeAccountingDraft(
    (bool, String)? previous, {
    required DateTime date,
    String? currency,
    num? exchangeRate,
  }) => AccountingPreview(
    date: date,
    description: '',
    value: previous?.$1 == true ? 1 : -1,
    primaryCategory: previous?.$2 ?? RecordCategories.uncategorized,
    currency: currency,
    exchangeRate: exchangeRate,
  );

  static PointRecordPreview homePointsDraft(
    (bool, String)? previous, {
    required DateTime date,
  }) => pointDraft(
    date: date,
    value: previous?.$1 == false ? -1 : 1,
    primaryCategory: previous?.$2,
  );

  static AccountingPreview accountingDraft({
    required DateTime date,
    String description = '',
    String? eventId,
    num? value,
    String? currency,
    String? primaryCategory,
    String? secondaryCategory,
  }) => AccountingPreview(
    date: date,
    description: description,
    eventId: eventId,
    value: value ?? -1,
    currency: currency,
    exchangeRate: null,
    primaryCategory: primaryCategory ?? RecordCategories.uncategorized,
    secondaryCategory: secondaryCategory,
  );

  static PointRecordPreview pointDraft({
    required DateTime date,
    String description = '',
    String? eventId,
    int? value,
    String? primaryCategory,
    String? secondaryCategory,
  }) => PointRecordPreview(
    date: date,
    description: description,
    eventId: eventId,
    value: value ?? 1,
    primaryCategory: primaryCategory ?? RecordCategories.uncategorized,
    secondaryCategory: secondaryCategory,
  );
  static (bool, String)? accountingDirectionAndCategory(RecordRow? row) =>
      _directionAndCategory(row, zeroIsPositive: false);

  static (bool, String)? pointDirectionAndCategory(RecordRow? row) =>
      _directionAndCategory(row, zeroIsPositive: true);

  static (bool, String)? _directionAndCategory(
    RecordRow? row, {
    required bool zeroIsPositive,
  }) {
    if (row == null) return null;
    final value = parseNumValue(row['value']);
    return (
      zeroIsPositive ? value >= 0 : value > 0,
      parseStringValue(row['primary_category'], fallback: 'uncategorized'),
    );
  }
}
