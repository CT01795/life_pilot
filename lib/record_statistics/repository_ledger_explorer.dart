import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/repository_local_record_history.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Scope is fixed before choosing a datasource. No completed server result is
/// cached, so a write followed by a refresh cannot return old explorer totals.
class RepositoryLedgerExplorer {
  const RepositoryLedgerExplorer(this.client, this.store);
  final SupabaseClient client;
  final LocalDataStore store;
  static const pageSize = 40;

  Future<LedgerExplorerPage<RecordRow>> page({
    required bool points,
    required String accountId,
    required String type,
    required LedgerExplorerFilter filter,
    required int offset,
  }) async {
    final session = client.auth.currentSession;
    final owner = session?.user.email?.trim().toLowerCase();
    if (session == null || owner == null || owner.isEmpty) {
      throw StateError('Authentication required');
    }
    void current() {
      if (client.auth.currentSession?.accessToken != session.accessToken) {
        throw StateError('Ledger explorer account changed');
      }
    }

    final local =
        await store.preferredLocation(owner) == DataStorageLocation.local;
    current();
    if (local) {
      final rows = await RepositoryLocalRecordHistory(store: store).accountRows(
        owner: owner,
        resource: points
            ? TableNames.pointRecordDetail
            : TableNames.accountingDetail,
        accountId: accountId,
        type: type,
      );
      current();
      return localPage(rows, filter: filter, offset: offset);
    }
    final data = await client.rpc(
      'get_my_ledger_explorer_page',
      params: {
        'p_kind': points ? 'points' : 'accounting',
        'p_account_id': accountId,
        'p_type': type,
        'p_keyword': filter.normalizedKeyword,
        'p_category': filter.category,
        'p_category_keys': filter.categoryKeys.toList()..sort(),
        'p_currency': filter.currency,
        'p_offset': offset,
        'p_limit': pageSize,
      },
    );
    current();
    if (data is! Map ||
        data['rows'] is! List ||
        (offset == 0 &&
            (data['positive'] is! num || data['negative'] is! num))) {
      throw const FormatException('Invalid ledger explorer response');
    }
    return LedgerExplorerPage(
      rows: List<RecordRow>.from(
        (data['rows'] as List).map((row) => RecordRow.from(row as Map)),
      ),
      nextOffset: tryParseIntValue(data['next_offset']),
      totals: offset == 0
          ? (
              positive: data['positive'] as num,
              negative: data['negative'] as num,
            )
          : null,
      accountTotal: tryParseNumValue(data['account_total']),
      latest: switch (data['latest']) {
        final Map row => RecordRow.from(row),
        _ => null,
      },
    );
  }

  static LedgerExplorerPage<RecordRow> localPage(
    Iterable<RecordRow> rows, {
    required LedgerExplorerFilter filter,
    required int offset,
  }) {
    num positive = 0, negative = 0, total = 0;
    final matched = <RecordRow>[];
    final currency = filter.currency;
    RecordRow? latest;
    for (final row in rows) {
      final value = parseNumValue(row['value']);
      if (offset == 0) {
        total += value;
        if (!isReservedRecordRow(row) &&
            (latest == null ||
                compareRecordRowsNewestFirst(row, latest) < 0 ||
                (compareRecordRowsNewestFirst(row, latest) == 0 &&
                    parseStringValue(
                          row['id'],
                        ).compareTo(parseStringValue(latest['id'])) >
                        0))) {
          latest = row;
        }
      }
      if (!filter.matches(row)) continue;
      matched.add(row);
      if (offset != 0 ||
          (currency != null &&
              currency.isNotEmpty &&
              row['currency'] != currency)) {
        continue;
      }
      if (value > 0) positive += value;
      if (value < 0) negative += value;
    }
    matched.sort((a, b) {
      final pin =
          (isReservedRecordRow(b) ? 1 : 0) - (isReservedRecordRow(a) ? 1 : 0);
      if (pin != 0) return pin;
      final date = compareRecordRowsNewestFirst(a, b);
      if (date != 0) return date;
      return parseStringValue(b['id']).compareTo(parseStringValue(a['id']));
    });
    return LedgerExplorerPage(
      rows: List.unmodifiable(matched.skip(offset).take(pageSize)),
      nextOffset: offset + pageSize < matched.length ? offset + pageSize : null,
      totals: offset == 0 ? (positive: positive, negative: negative) : null,
      accountTotal: offset == 0 ? total : null,
      latest: latest,
    );
  }
}
