import 'package:collection/collection.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/repository_local_record_history.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_row_utils.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef _DatedLedgerRow = ({RecordRow row, DateTime? date, bool reserved});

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
      filter.hasDates
          ? 'get_my_ledger_explorer_page_v3'
          : 'get_my_ledger_explorer_page_v2',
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
        'p_positive': filter.positive,
        if (filter.hasDates) ...{
          'p_from_inclusive': filter.fromDay?.toUtc().toIso8601String(),
          'p_before_exclusive': filter.beforeDay?.toUtc().toIso8601String(),
        },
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
    var matchesCount = 0;
    final currency = filter.currency;
    _DatedLedgerRow? latest;
    int compare(_DatedLedgerRow a, _DatedLedgerRow b) {
      if (a.reserved != b.reserved) return a.reserved ? -1 : 1;
      final date = compareRecordDatesNewestFirst(a.date, b.date);
      return date != 0
          ? date
          : parseStringValue(
              b.row['id'],
            ).compareTo(parseStringValue(a.row['id']));
    }

    final windowEnd = offset + pageSize;
    final window = HeapPriorityQueue<_DatedLedgerRow>((a, b) => compare(b, a));
    final matchesRow = filter.prepareMatcher();
    for (final row in rows) {
      final matches = matchesRow(row);
      if (!matches && offset != 0) continue;
      final entry = (
        row: row,
        date: tryParseDateTimeValue(row['date']),
        reserved: isReservedRecordRow(row),
      );
      final value = offset == 0 ? parseNumValue(row['value']) : 0;
      if (offset == 0) {
        total += value;
        if (!entry.reserved && (latest == null || compare(entry, latest) < 0)) {
          latest = entry;
        }
      }
      if (!matches) continue;
      matchesCount++;
      if (window.length < windowEnd) {
        window.add(entry);
      } else if (compare(entry, window.first) < 0) {
        window.removeFirst();
        window.add(entry);
      }
      if (offset != 0 ||
          (currency != null &&
              currency.isNotEmpty &&
              row['currency'] != currency)) {
        continue;
      }
      if (value > 0) positive += value;
      if (value < 0) negative += value;
    }
    final sortedWindow = window.toUnorderedList()..sort(compare);
    return LedgerExplorerPage(
      rows: List.unmodifiable(
        sortedWindow.skip(offset).map((entry) => entry.row),
      ),
      nextOffset: windowEnd < matchesCount ? windowEnd : null,
      totals: offset == 0 ? (positive: positive, negative: negative) : null,
      accountTotal: offset == 0 ? total : null,
      latest: latest?.row,
    );
  }
}
