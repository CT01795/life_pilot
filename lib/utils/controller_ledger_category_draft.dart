import 'package:life_pilot/utils/record_categories.dart';

/// Keeps category changes in the editor draft; does not perform writes.
final class ControllerLedgerCategoryDraft {
  ControllerLedgerCategoryDraft({
    required this._positive,
    required this._category,
    required this.categories,
    this.onDirectionChange,
  });

  final List<String> Function(bool positive) categories;
  final String Function(bool positive, String current)? onDirectionChange;
  bool _positive;
  String _category;

  bool get positive => _positive;
  String get category => _category;
  List<String> get options => categories(_positive);
  String get displayedCategory =>
      options.contains(_category) ? _category : RecordCategories.uncategorized;

  void selectDirection(bool positive) {
    if (_positive == positive) return;
    _positive = positive;
    _category = onDirectionChange?.call(positive, _category) ?? _category;
  }

  bool selectCategory(String category, {required bool forDirection}) {
    if (forDirection != _positive || !options.contains(category)) return false;
    _category = category;
    return true;
  }
}
