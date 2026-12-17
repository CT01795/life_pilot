import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';

void main() {
  testWidgets(
    'filters debounce typing, clear immediately, and reset together',
    (tester) async {
      final state = ControllerLedgerFilters();
      state.selectCategory('transport', () {});
      state.selectDirection(false, () {});
      var changes = 0;
      void input(String text) => state.debounce(text, () => changes++);
      input('tr');
      await tester.pump(const Duration(milliseconds: 200));
      input(' TRANS ');
      await tester.pump(const Duration(milliseconds: 249));
      expect(changes, 0);
      await tester.pump(const Duration(milliseconds: 1));
      final filter = state.query(
        categories: ['transport', 'food'],
        label: (key) => key == 'transport' ? 'Transit' : 'Food',
        currency: 'TWD',
      );
      expect(filter.keyword, 'trans');
      expect(filter.category, 'transport');
      expect(filter.categoryKeys, {'transport'});
      expect(filter.positive, isFalse);
      expect(filter.currency, 'TWD');
      input(' Trans ');
      state.selectCategory('transport', () => changes++);
      state.selectDirection(false, () => changes++);
      await tester.pump(const Duration(milliseconds: 250));
      expect(changes, 1);
      input('pending');
      input('');
      expect(changes, 2);
      await tester.pump(const Duration(milliseconds: 300));
      expect(changes, 2);
      state.reset();
      expect(state.keyword, '');
      expect(state.category, isNull);
      expect(state.positive, isNull);
    },
  );
}
