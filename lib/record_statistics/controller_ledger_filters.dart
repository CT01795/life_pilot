import 'dart:async';

import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/value_parser.dart';

/// Shared user-selected filters; the owning controller still reads rows and
/// totals from its own data source.
class ControllerLedgerFilters {
  Timer? _pending;
  String _keyword = '';
  String get keyword => _keyword;
  String? _category;
  String? get category => _category;
  bool? _positive;
  bool? get positive => _positive;

  void selectCategory(String? value, void Function() apply) {
    if (_category == value) return;
    _category = value;
    apply();
  }

  void selectDirection(bool? value, void Function() apply) {
    if (_positive == value) return;
    _positive = value;
    apply();
  }

  void applyKeyword(String text) {
    cancelPending();
    _keyword = normalizeStringValue(text);
  }

  void reset() {
    applyKeyword('');
    _category = null;
    _positive = null;
  }

  void debounce(String text, void Function() apply) {
    cancelPending();
    final keyword = normalizeStringValue(text);
    if (keyword == _keyword) return;
    void commit() {
      _pending = null;
      _keyword = keyword;
      apply();
    }

    if (keyword.isEmpty) {
      commit();
    } else {
      _pending = Timer(const Duration(milliseconds: 250), commit);
    }
  }

  void cancelPending() {
    _pending?.cancel();
    _pending = null;
  }

  LedgerExplorerFilter query({
    required Iterable<String> categories,
    required String Function(String) label,
    String? currency,
  }) => LedgerExplorerFilter(
    keyword: _keyword,
    category: category,
    positive: positive,
    currency: currency,
    categoryKeys: {
      if (_keyword.isNotEmpty)
        for (final key in categories)
          if (normalizeStringValue(label(key)).contains(_keyword)) key,
    },
  );
}
