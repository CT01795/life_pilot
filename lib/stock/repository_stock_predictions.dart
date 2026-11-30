import 'package:life_pilot/stock/model_stock.dart';
import 'package:life_pilot/stock/model_stock_predictions.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The newest prediction snapshot and its date are read atomically in one
/// authenticated request. Historical reads use an explicit UTC day window;
/// server-side updates remain separate.
class RepositoryStockPredictions {
  RepositoryStockPredictions({this._client});
  final SupabaseClient? _client;

  Future<List<ModelStock>> readLatest() async {
    final rows = await (_client ?? supabase)
        .from(TableNames.stockPredicted)
        .select('date,data')
        .order('date', ascending: false)
        .limit(1);
    if (rows.isEmpty || rows.first['data'] is! List) return [];
    return ModelStockPredictions.decode(
      rows.first['data'] as List,
      origin: StockDataOrigin.cloud,
    );
  }

  Future<bool> hasPredictionForDate(DateTime date) async {
    final utcDay = DateTime.utc(date.year, date.month, date.day);
    final result = await (_client ?? supabase).rpc(
      'has_stock_prediction_for_day',
      params: {'p_day': utcDay.toIso8601String().split('T').first},
    );
    if (result is! bool) {
      throw const FormatException(
        'Invalid stock prediction existence response',
      );
    }
    return result;
  }

  Future<List<ModelStock>> readDate(DateTime date) async {
    // Preserve selected calendar-day semantics, not date.toUtc() (which can
    // shift a local midnight into the previous day).
    final start = DateTime.utc(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    final rows = await (_client ?? supabase)
        .from(TableNames.stockPredicted)
        .select('data')
        .gte('date', start.toIso8601String())
        .lt('date', end.toIso8601String())
        .limit(1);
    if (rows.isEmpty || rows.first['data'] is! List) return [];
    return ModelStockPredictions.decode(
      rows.first['data'] as List,
      origin: StockDataOrigin.cloud,
    );
  }
}
