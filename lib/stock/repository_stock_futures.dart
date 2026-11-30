import 'package:intl/intl.dart';
import 'package:life_pilot/stock/model_stock_futures.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Authenticated, read-only cloud access. RLS remains authoritative; never
/// route failed reads through a privileged backend or embed a service key.
class RepositoryStockFutures {
  RepositoryStockFutures({this._client});
  final SupabaseClient? _client;

  Future<
    ({List<Map<String, dynamic>> current, List<Map<String, dynamic>> previous})
  >
  readComparison(DateTime date, {required int lookbackDays}) async {
    final response = await (_client ?? supabase).rpc(
      'get_stock_futures_comparison',
      params: {
        'p_day': DateFormat('yyyy-MM-dd').format(date),
        'p_lookback_days': lookbackDays,
      },
    );
    if (response is! Map ||
        response['current'] is! List ||
        response['previous'] is! List) {
      throw const FormatException('Invalid stock futures comparison');
    }
    List<Map<String, dynamic>> sorted(Object? raw) =>
        (raw as List)
            .map((row) => Map<String, dynamic>.from(row as Map))
            .toList()
          ..sort(ModelStockFutures.compareRows);
    return (
      current: sorted(response['current']),
      previous: sorted(response['previous']),
    );
  }
}
