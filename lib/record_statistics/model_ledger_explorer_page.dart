import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/value_parser.dart';

class LedgerExplorerFilter {
  const LedgerExplorerFilter({
    this.keyword = '',
    this.category,
    this.categoryKeys = const {},
    this.currency,
    this.positive,
  });
  final String keyword;
  final String? category;
  final Set<String> categoryKeys;
  final String? currency;
  final bool? positive;
  String get normalizedKeyword => normalizeStringValue(keyword);

  bool sameQueryAs(LedgerExplorerFilter other) =>
      normalizedKeyword == other.normalizedKeyword &&
      category == other.category &&
      currency == other.currency &&
      positive == other.positive &&
      categoryKeys.length == other.categoryKeys.length &&
      categoryKeys.containsAll(other.categoryKeys);

  /// Builds the normalized predicate once for an account scan.
  bool Function(Map) prepareMatcher() {
    final query = normalizedKeyword;
    return (row) => _matches(query, row);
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
}

typedef LedgerExplorerTotals = ({num positive, num negative});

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
