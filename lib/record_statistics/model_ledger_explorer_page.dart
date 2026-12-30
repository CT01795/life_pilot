import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';

class LedgerExplorerFilter {
  const LedgerExplorerFilter({
    this.keyword = '',
    this.category,
    this.categoryKeys = const {},
    this.currency,
    this.positive,
    this.fromDay,
    this.throughDay,
  });
  final String keyword;
  final String? category;
  final Set<String> categoryKeys;
  final String? currency;
  final bool? positive;
  final DateTime? fromDay, throughDay;
  bool get hasDates => fromDay != null || throughDay != null;
  DateTime? get beforeDay => switch (throughDay) {
    final day? => DateTime(day.year, day.month, day.day + 1),
    null => null,
  };
  String get normalizedKeyword => normalizeStringValue(keyword);

  bool sameQueryAs(LedgerExplorerFilter other) =>
      normalizedKeyword == other.normalizedKeyword &&
      category == other.category &&
      currency == other.currency &&
      positive == other.positive &&
      fromDay == other.fromDay &&
      throughDay == other.throughDay &&
      categoryKeys.length == other.categoryKeys.length &&
      categoryKeys.containsAll(other.categoryKeys);

  /// Builds the normalized predicate once for an account scan.
  bool Function(Map) prepareMatcher() {
    final query = normalizedKeyword;
    final dateMatches = hasDates ? prepareDateMatcher() : null;
    return (row) =>
        (dateMatches?.call(row['date']) ?? true) && _matches(query, row);
  }

  bool _matches(String query, Map row) {
    if (positive case final direction?) {
      final value = parseNumValue(row['value']);
      if (direction ? value <= 0 : value >= 0) return false;
    }
    final storedCategory = parseStringValue(row['primary_category']);
    final primary = storedCategory.isEmpty
        ? RecordCategories.uncategorized
        : storedCategory;
    if (category != null && category != primary) return false;
    return query.isEmpty ||
        categoryKeys.contains(primary) ||
        [
          row['description'],
          row['group'],
          primary,
        ].any((value) => parseStringValue(value).toLowerCase().contains(query));
  }

  bool Function(Object?) prepareDateMatcher() {
    final start = fromDay;
    final before = beforeDay;
    return (value) {
      if (start == null && before == null) return true;
      final date = tryParseDateTimeValue(value);
      if (date == null) return false;
      return !(start?.isAfter(date) ?? false) &&
          (before?.isAfter(date) ?? true);
    };
  }
}

typedef LedgerExplorerTotals = ({num positive, num negative});

typedef LedgerExplorerOrder = ({String id, String category, DateTime? date});

int compareLedgerExplorerOrder(LedgerExplorerOrder a, LedgerExplorerOrder b) {
  final aReserved = a.category == reservedRecordCategory;
  final bReserved = b.category == reservedRecordCategory;
  if (aReserved != bReserved) return aReserved ? -1 : 1;
  final byDate = compareRecordDatesNewestFirst(a.date, b.date);
  return byDate != 0 ? byDate : b.id.compareTo(a.id);
}

/// Apply one committed edit to the visible window without recalculating totals.
List<T> patchLedgerExplorerEntry<T>(
  Iterable<T> rows, {
  required String id,
  required LedgerExplorerOrder Function(T) order,
  required T? Function(T) patch,
}) {
  final result = <T>[];
  for (final row in rows) {
    final next = order(row).id == id ? patch(row) : row;
    if (next != null) result.add(next);
  }
  result.sort((a, b) => compareLedgerExplorerOrder(order(a), order(b)));
  return List.unmodifiable(result);
}

class LedgerExplorerPage<T> {
  const LedgerExplorerPage({
    required this.rows,
    required this.nextOffset,
    this.totals,
    this.accountTotal,
    this.latest,
  });
  final List<T> rows;
  final int? nextOffset;
  final LedgerExplorerTotals? totals;
  final num? accountTotal;
  final T? latest;

  LedgerExplorerPage<U> map<U>(U Function(T) convert) => LedgerExplorerPage(
    rows: List.unmodifiable(rows.map(convert)),
    nextOffset: nextOffset,
    totals: totals,
    accountTotal: accountTotal,
    latest: switch (latest) {
      final T row => convert(row),
      _ => null,
    },
  );
}
