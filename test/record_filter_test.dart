import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/repository_ledger_explorer.dart';

void main() {
  test(
    'direction and search apply to the full result and leave defaults unfiltered',
    () {
      final rows = <Map<String, dynamic>>[
        for (var i = 0; i < 43; i++)
          {
            'id': 'match-$i',
            'date': '2026-10-01',
            'value': -1,
            'primary_category': 'food',
            'group': 'coffee',
          },
        {
          'id': 'zero',
          'date': '2026-10-02',
          'value': 0,
          'primary_category': 'food',
          'group': 'coffee',
        },
        {
          'id': 'credit',
          'date': '2026-10-03',
          'value': 7,
          'primary_category': 'food',
          'group': 'coffee',
        },
        {
          'id': 'latest',
          'date': '2026-10-04',
          'value': 8,
          'primary_category': 'other',
        },
        {
          'id': 'reserved',
          'date': '2026-10-05',
          'value': 9,
          'primary_category': 'reserved',
        },
      ];
      const filter = LedgerExplorerFilter(
        keyword: 'coffee',
        category: 'food',
        positive: false,
      );
      final first = RepositoryLedgerExplorer.localPage(
        rows,
        filter: filter,
        offset: 0,
      );
      expect(first.rows, hasLength(40));
      expect(first.totals, (positive: 0, negative: -43));
      expect(first.latest?['id'], 'latest');
      final later = RepositoryLedgerExplorer.localPage(
        rows,
        filter: filter,
        offset: first.nextOffset!,
      );
      expect(later.rows, hasLength(3));
      expect(later.totals, isNull);
      expect(later.nextOffset, isNull);
      final positive = RepositoryLedgerExplorer.localPage(
        rows,
        filter: const LedgerExplorerFilter(keyword: 'coffee', positive: true),
        offset: 0,
      );
      expect(positive.rows.single['id'], 'credit');
      expect(positive.totals, (positive: 7, negative: 0));
    },
  );
}
