import 'package:life_pilot/accounting/controller_ledger_picker_paging.dart';
import 'package:life_pilot/utils/enum.dart';

typedef LinkedLedgerAccountReader<T> =
    Future<List<T>> Function(AccountCategory, String, int, int);

/// Owns the linkable-account filters. The existing reader and offset contract
/// are unchanged; page-level retry behavior belongs to the paging controller.
class ControllerLinkedLedgerPicker<T>
    extends ControllerLedgerPickerPaging<T, int> {
  ControllerLinkedLedgerPicker({
    required LinkedLedgerAccountReader<T> load,
    required super.keyOf,
    required super.isCurrent,
  }) : _load = load,
       super(read: _reader(load, AccountCategory.personal, ''));

  static const _pageSize = 20;
  final LinkedLedgerAccountReader<T> _load;
  AccountCategory _category = AccountCategory.personal;
  String _search = '';

  AccountCategory get category => _category;
  bool get searching => _search.isNotEmpty;

  bool selectCategory(AccountCategory category) {
    if (!isCurrent() || _category == category) return false;
    _category = category;
    changeQuery(_reader(_load, _category, _search));
    return true;
  }

  bool search(String value) {
    final next = value.trim();
    if (!isCurrent() || _search == next) return false;
    _search = next;
    changeQuery(
      _reader(_load, _category, _search),
      debounce: const Duration(milliseconds: 250),
    );
    return true;
  }

  bool canSelect(T row) => isCurrent() && rows.contains(row);

  static LedgerPickerReader<T, int> _reader<T>(
    LinkedLedgerAccountReader<T> load,
    AccountCategory category,
    String search,
  ) => (cursor) async {
    final offset = cursor ?? 0;
    final result = await load(category, search, offset, _pageSize + 1);
    return (
      rows: result.take(_pageSize).toList(),
      next: result.length > _pageSize ? offset + _pageSize : null,
    );
  };
}
