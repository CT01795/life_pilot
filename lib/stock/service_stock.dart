// lib/services/stock_service.dart
import 'dart:async';
import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:life_pilot/stock/model_stock.dart';
import 'package:life_pilot/stock/model_stock_predictions.dart';
import 'package:life_pilot/stock/model_stock_strategy.dart';
import 'package:life_pilot/stock/model_stock_futures.dart';
import 'package:life_pilot/stock/stock_parser.dart';
import 'package:life_pilot/stock/repository_stock_futures.dart';
import 'package:life_pilot/stock/repository_stock_predictions.dart';
import 'package:life_pilot/stock/repository_stock_institutionals.dart';

export 'package:life_pilot/stock/stock_parser.dart';
export 'package:life_pilot/stock/model_stock_strategy.dart' show SimpleStrategy;
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/value_parser.dart';

typedef _StockDateStatus = ({
  bool closingPricesComplete,
  bool marketInputsComplete,
  bool inputsComplete,
  bool technicalReady,
  bool marketRepairPending,
  bool predictionReady,
});

class ServiceStock {
  static const _stockDailyPriceBatchSize = 200;
  // Three backend preflight requests can each wait up to 30 seconds.
  static const _resetTimeout = Duration(seconds: 120);
  // The proxy permits a 10 second connection and a 180 second read wait.
  static const _externalReportTimeout = Duration(seconds: 210);

  Future<dynamic> _fetchReport(Map<String, dynamic> body) async {
    final result = await api.post(
      'event/get_url_data',
      body,
      requestTimeout: _externalReportTimeout,
    );
    if (result is! Map || result['status'] != 'ok') {
      final url = Uri.tryParse(body['url']?.toString() ?? '');
      throw ServiceApiException(
        path: 'event/get_url_data',
        message:
            'Stock report request failed: ${url?.host}${url?.path} '
            '${result is Map ? result['message'] ?? '' : 'Invalid response'}',
      );
    }
    return result;
  }

  static const _modelTrainingPollInterval = Duration(seconds: 10);
  static const _modelTrainingTimeout = Duration(hours: 2);
  static const _maxFuturesLookbackDays = 14;

  final RepositoryStockFutures _futuresRepository;
  final RepositoryStockPredictions _predictionsRepository;
  final RepositoryStockInstitutionals _institutionalsRepository;

  ServiceStock({
    RepositoryStockFutures? futuresRepository,
    RepositoryStockPredictions? predictionsRepository,
    RepositoryStockInstitutionals? institutionalsRepository,
  }) : _futuresRepository = futuresRepository ?? RepositoryStockFutures(),
       _predictionsRepository =
           predictionsRepository ?? RepositoryStockPredictions(),
       _institutionalsRepository =
           institutionalsRepository ?? RepositoryStockInstitutionals();

  List<ModelStock> stocks = [];
  Future<void> loadRawData() async {
    final taipeiNow = DateTime.now().toUtc().add(const Duration(hours: 8));
    final today = DateTime.utc(taipeiNow.year, taipeiNow.month, taipeiNow.day);
    final cutoffDate = today.subtract(Duration(days: 370));
    await api.post('stock/delete_stock_daily_price', {
      'table_name': TableNames.stockDailyPrice,
      'date': cutoffDate.toUtc().toIso8601String(),
    });
    await api.post('stock/delete_stock_date', {
      'table_name': TableNames.stockDate,
      'date': cutoffDate.toUtc().toIso8601String(),
    });
    int checkDates = 10;
    int minDayValue = 1;
    if (taipeiNow.hour >= 17) {
      minDayValue = 0;
    }
    for (int i = checkDates; i >= minDayValue; i--) {
      DateTime targetDate = today.subtract(Duration(days: i));
      logger.i(
        "Loading stock data for date: ${DateFormat('yyyy-MM-dd').format(targetDate)}",
      );
      await updateDailyStockDate(targetDate);
    }
  }

  Future<void> updateDailyStockDate(DateTime date) async {
    final day = DateTime.utc(date.year, date.month, date.day);
    await _updateStockDay(day);
  }

  _StockDateStatus _readSelectedDateStatus(dynamic result) {
    if (result is! Map ||
        result['closing_prices_complete'] is! bool ||
        result['market_inputs_complete'] is! bool ||
        result['inputs_complete'] is! bool ||
        result['technical_ready'] is! bool ||
        result['market_repair_pending'] is! bool ||
        result['prediction_ready'] is! bool) {
      throw const FormatException('Invalid selected stock date status');
    }
    return (
      closingPricesComplete: result['closing_prices_complete'] as bool,
      marketInputsComplete: result['market_inputs_complete'] as bool,
      inputsComplete: result['inputs_complete'] as bool,
      technicalReady: result['technical_ready'] as bool,
      marketRepairPending: result['market_repair_pending'] as bool,
      predictionReady: result['prediction_ready'] as bool,
    );
  }

  /// Backfill only one day. The rolling cleanup and newest-date training
  /// remain exclusive to the normal startup workflow.
  Future<bool> runSelectedDate(DateTime selected) => _updateStockDay(
    DateTime.utc(selected.year, selected.month, selected.day),
  );

  Future<bool> _updateStockDay(DateTime day) async {
    if (day.weekday >= DateTime.saturday) return false;
    final dayKey = DateFormat('yyyy-MM-dd').format(day);
    final training = {'date': dayKey, 'target': 'training'};
    final published = {'date': dayKey, 'target': 'published'};
    const status = 'stock/selected_date_status';
    const reset = 'stock/reset_selected_date';
    Future<_StockDateStatus> trainingStatus() async =>
        _readSelectedDateStatus(await api.post(status, training));
    Future<_StockDateStatus> publishedStatus() async =>
        _readSelectedDateStatus(await apiPublished.post(status, published));
    final states = await Future.wait([trainingStatus(), publishedStatus()]);
    var source = states[0];
    var destination = states[1];
    if (source.marketInputsComplete &&
        source.inputsComplete &&
        source.technicalReady &&
        !source.marketRepairPending &&
        source.predictionReady &&
        destination.inputsComplete &&
        destination.predictionReady &&
        destination.technicalReady) {
      return true;
    }

    final rebuild = !source.marketInputsComplete;
    if (rebuild) {
      // The training backend verifies both dated closing quote feeds before
      // deleting anything. A weekday without a trading report is not repairable.
      final trainingReset = await api.post(
        reset,
        training,
        requestTimeout: _resetTimeout,
      );
      if (trainingReset is Map &&
          trainingReset['status'] == 'no_trading_data') {
        return false;
      }
      _requireStockReset(trainingReset);
      await loadRawDataTWSE(day);
      await loadRawDataOTC(day);
      if (!(await trainingStatus()).closingPricesComplete) {
        throw StateError('$dayKey: TWSE and TPEx closing prices are required');
      }
      await loadStockInstitutionalTWSE(day);
      await loadStockInstitutionalOTC(day);
      source = await trainingStatus();
      if (!source.marketInputsComplete) {
        throw StateError('$dayKey: TWSE and TPEx market inputs are required');
      }
    }
    if (!source.inputsComplete) {
      await loadFuturesInstitutional(day);
      source = await trainingStatus();
    }
    if (!source.marketInputsComplete || !source.inputsComplete) {
      throw StateError('$dayKey: stock inputs are incomplete');
    }

    // Only a true market rebuild should replace the published date. Wait
    // until the training inputs have all been downloaded and checked.
    final replacePublication = rebuild || source.marketRepairPending;
    if (replacePublication) {
      _requireStockReset(
        await apiPublished.post(
          reset,
          published,
          requestTimeout: _resetTimeout,
        ),
      );
    }
    if (replacePublication || !destination.inputsComplete) {
      await insertStockInstitutionalToSupabase(day);
      await insertFuturesToSupabase(day);
      destination = await publishedStatus();
      if (!destination.inputsComplete) {
        throw StateError('$dayKey: stock publication inputs are incomplete');
      }
    }
    if (!source.technicalReady) {
      await _calculateTechnicalIndicators(day);
    }
    if (!source.predictionReady) {
      await api.post('stock/update_model_for_date', {
        'prediction_date': dayKey,
      });
      if (!await _waitForModelTraining(predictionDate: dayKey)) return false;
    }
    if (!destination.predictionReady) {
      final models = await fetchStocksFromApiMac(day);
      if (models == null || models.isEmpty) return false;
      await insertFromApi(models, day);
      destination = await publishedStatus();
      if (!destination.inputsComplete || !destination.predictionReady) {
        return false;
      }
    }
    if (!destination.technicalReady) await _publishTechnicalMarker(day);
    return true;
  }

  void _requireStockReset(dynamic result) {
    if (result is! Map || result['status'] != 'ok') {
      throw const FormatException('Invalid stock date reset response');
    }
  }

  Future<void> loadRawDataTWSE(DateTime date) async {
    String type = Source.twse;
    if (await isDataExist(date, type)) {
      return;
    }
    final dateStr =
        "${date.year}${padIntValue(date.month)}${padIntValue(date.day)}";
    final url =
        "https://www.twse.com.tw/exchangeReport/MI_INDEX?response=json&date=$dateStr&type=ALLBUT0999";

    final response = await _fetchReport({'url': url, 'method': 'GET'});
    final data = jsonDecode(response["data"]);
    if (data is! Map || data['date']?.toString() != dateStr) return;

    final tables = data['tables'];

    if (tables == null) {
      return;
    }
    for (Map table in tables) {
      if (!parseStringValue(table["title"]).contains("每日收盤行情")) {
        continue;
      }
      List<dynamic> fields = table["fields"];
      Map<String, String> chtToEn = {
        "證券代號": "security_code",
        "證券名稱": "security_name",
        "成交股數": "traded_number",
        "成交筆數": "transactions_number",
        "成交金額": "transaction_amount",
        "開盤價": "opening_price",
        "最高價": "highest_price",
        "最低價": "lowest_price",
        "收盤價": "closing_price",
        "漲跌(+/-)": "change",
        "漲跌價差": "price_difference",
        "最後揭示買價": "final_reveal_buying_price",
        "最後揭示買量": "final_reveal_buying_volume",
        "最後揭示賣價": "final_reveal_selling_price",
        "最後揭示賣量": "final_reveal_selling_volume",
        "本益比": "pe_ratio",
      };
      Map<String, int> enToIndex = {};
      for (int i = 0; i < fields.length; i++) {
        final key = chtToEn[fields[i]];
        if (key != null) enToIndex[key] = i;
      }
      List<dynamic> data = table["data"];
      List<Map<String, dynamic>> batch = [];
      var hasQuotes = false;
      for (int j = 0; j < data.length; j++) {
        final stock = StockParser.parse(data[j], enToIndex, date, false, type);
        if (stock == null) {
          continue;
        }
        hasQuotes = true;
        batch.add(stock.toJson());
        if (batch.length >= _stockDailyPriceBatchSize) {
          await api.postWithRetry('stock/insert_stock_daily_price_batch', {
            'table_name': TableNames.stockDailyPrice,
            'stocks': batch,
          });
          batch.clear();
        }
      }
      if (batch.isNotEmpty) {
        await api.postWithRetry('stock/insert_stock_daily_price_batch', {
          'table_name': TableNames.stockDailyPrice,
          'stocks': batch,
        });
        batch.clear();
      }

      if (!hasQuotes) continue;
      await api.post('stock/insert_stock_date_batch', {
        'table_name': TableNames.stockDate,
        'stocks': [
          {'date': date.toUtc().toIso8601String(), 'type': type},
        ],
      });
    }
  }

  Future<void> loadStockInstitutionalTWSE(DateTime date) async {
    const type = Source.twse;
    final dateStr =
        "${date.year}${padIntValue(date.month)}${padIntValue(date.day)}";
    final url =
        "https://www.twse.com.tw/rwd/zh/fund/T86?date=$dateStr&selectType=ALL&response=json";

    final response = await _fetchReport({'url': url, 'method': 'GET'});
    Map dataSource = jsonDecode(response["data"]);
    if (normalizeStringValue(dataSource["stat"]) != 'ok') return;
    List<dynamic> fields = dataSource["fields"];

    Map<String, String> chtToEn = {
      "證券代號": "stock_no",
      "證券名稱": "stock_name",
      "外陸資買進股數(不含外資自營商)": "foreign_buy",
      "外陸資賣出股數(不含外資自營商)": "foreign_sell",
      "外陸資買賣超股數(不含外資自營商)": "foreign_diff",
      "外資自營商買進股數": "foreign_dealer_buy",
      "外資自營商賣出股數": "foreign_dealer_sell",
      "外資自營商買賣超股數": "foreign_dealer_diff",
      "投信買進股數": "trust_buy",
      "投信賣出股數": "trust_sell",
      "投信買賣超股數": "trust_diff",
      "自營商買賣超股數": "dealer_diff",
      "自營商買進股數(自行買賣)": "dealer_self_buy",
      "自營商賣出股數(自行買賣)": "dealer_self_sell",
      "自營商買賣超股數(自行買賣)": "dealer_self_diff",
      "自營商買進股數(避險)": "dealer_hedge_buy",
      "自營商賣出股數(避險)": "dealer_hedge_sell",
      "自營商買賣超股數(避險)": "dealer_hedge_diff",
      "三大法人買賣超股數": "total_diff",
    };
    Map<String, int> enToIndex = {};
    for (int i = 0; i < fields.length; i++) {
      final key = chtToEn[fields[i]];
      if (key != null) enToIndex[key] = i;
    }
    List<dynamic> data = dataSource["data"];
    List<Map<String, dynamic>> batch = [];
    for (int j = 0; j < data.length; j++) {
      final stockInstitutional = StockParser.parseT86(
        data[j],
        enToIndex,
        date,
        type,
      );
      if (stockInstitutional == null) {
        continue;
      }
      batch.add(stockInstitutional);
      if (batch.length >= 100) {
        await api.postWithRetry('stock/insert_stock_institutional_batch', {
          'table_name': TableNames.stockInstitutional,
          'stocks': batch,
        }, persistentConnection: false);
        batch.clear();
      }
    }
    if (batch.isNotEmpty) {
      await api.postWithRetry('stock/insert_stock_institutional_batch', {
        'table_name': TableNames.stockInstitutional,
        'stocks': batch,
      }, persistentConnection: false);
      batch.clear();
    }
  }

  Future<void> loadStockInstitutionalOTC(DateTime date) async {
    const type = Source.tpex;
    final dateStr =
        "${date.year}/${padIntValue(date.month)}/${padIntValue(date.day)}";
    final url = "https://www.tpex.org.tw/www/zh-tw/insti/dailyTrade";

    final body = {
      "type": "Daily",
      "sect": "AL",
      "date": dateStr,
      "id": "",
      "response": "json",
    };

    final response = await _fetchReport({
      'url': url,
      'method': 'POST',
      'body': body,
    });
    Map dataSource = jsonDecode(response["data"]);

    final tables = dataSource["tables"];
    if (tables is! List || tables.isEmpty) return;

    Map<String, int> enToIndex = {
      "stock_no": 0,
      "stock_name": 1,
      "foreign_buy": 2,
      "foreign_sell": 3,
      "foreign_diff": 4,
      "foreign_dealer_buy": 5,
      "foreign_dealer_sell": 6,
      "foreign_dealer_diff": 7,
      "trust_buy": 11,
      "trust_sell": 12,
      "trust_diff": 13,
      "dealer_diff": 22,
      "dealer_self_buy": 14,
      "dealer_self_sell": 15,
      "dealer_self_diff": 16,
      "dealer_hedge_buy": 17,
      "dealer_hedge_sell": 18,
      "dealer_hedge_diff": 19,
      "total_diff": 23,
    };

    List<dynamic> data = tables[0]["data"];
    List<Map<String, dynamic>> batch = [];
    for (int j = 0; j < data.length; j++) {
      final stockInstitutional = StockParser.parseT86(
        data[j],
        enToIndex,
        date,
        type,
      );
      if (stockInstitutional == null) {
        continue;
      }
      batch.add(stockInstitutional);
      if (batch.length >= 100) {
        await api.postWithRetry('stock/insert_stock_institutional_batch', {
          'table_name': TableNames.stockInstitutional,
          'stocks': batch,
        }, persistentConnection: false);
        batch.clear();
      }
    }
    if (batch.isNotEmpty) {
      await api.postWithRetry('stock/insert_stock_institutional_batch', {
        'table_name': TableNames.stockInstitutional,
        'stocks': batch,
      }, persistentConnection: false);
      batch.clear();
    }
  }

  Future<void> loadRawDataOTC(DateTime date) async {
    String type = Source.tpex;
    if (await isDataExist(date, type)) {
      return;
    }
    final dateStr =
        "${date.year}/${padIntValue(date.month)}/${padIntValue(date.day)}";
    final url =
        "https://www.tpex.org.tw/www/zh-tw/afterTrading/otc?date=$dateStr&type=AL&id=&response=json";

    final response = await _fetchReport({'url': url, 'method': 'GET'});

    final rawData = jsonDecode(response["data"]);
    if (rawData is! Map ||
        rawData['date']?.toString() != dateStr.replaceAll('/', '')) {
      return;
    }
    final tables = rawData['tables'];

    if (tables is! List || tables.isEmpty) {
      return;
    }

    List<dynamic> fields = tables[0]["fields"];
    Map<String, String> chtToEn = {
      "代號": "security_code", //
      "名稱": "security_name", //
      "收盤": "closing_price", //
      "開盤": "opening_price", //
      "最高": "highest_price", //
      "最低": "lowest_price", //
      "成交股數": "traded_number", //
      "成交金額(元)": "transaction_amount", //
      "成交筆數": "transactions_number", //
      "最後買價": "final_reveal_buying_price", //
      "最後買量": "final_reveal_buying_volume", //
      "最後賣價": "final_reveal_selling_price", //
      "最後賣量": "final_reveal_selling_volume", //
      "漲跌(+/-)": "change",
      "漲跌": "price_difference", //
    };
    Map<String, int> enToIndex = {};
    for (int i = 0; i < fields.length; i++) {
      final key = chtToEn[parseStringValue(fields[i]).trim().split("<")[0]];
      if (key != null) enToIndex[key] = i;
    }
    List<dynamic> data = tables[0]["data"];
    List<Map<String, dynamic>> batch = [];
    var hasQuotes = false;
    for (int j = 0; j < data.length; j++) {
      final stock = StockParser.parse(data[j], enToIndex, date, true, type);
      if (stock == null) {
        continue;
      }
      hasQuotes = true;
      batch.add(stock.toJson());
      if (batch.length >= _stockDailyPriceBatchSize) {
        await api.postWithRetry('stock/insert_stock_daily_price_batch', {
          'table_name': TableNames.stockDailyPrice,
          'stocks': batch,
        });
        batch.clear();
      }
    }
    if (batch.isNotEmpty) {
      await api.postWithRetry('stock/insert_stock_daily_price_batch', {
        'table_name': TableNames.stockDailyPrice,
        'stocks': batch,
      });
      batch.clear();
    }
    if (!hasQuotes) return;
    await api.post('stock/insert_stock_date_batch', {
      'table_name': TableNames.stockDate,
      'stocks': [
        {'date': date.toUtc().toIso8601String(), 'type': type},
      ],
    });
  }

  Future<void> insertStockInstitutionalToSupabase(DateTime date) async {
    final result = await api.post('stock/select_stock_institutional', {
      'date': DateFormat('yyyy-MM-dd').format(date),
    });

    if (result is! List || result.isEmpty) {
      logger.w(
        'No institutional data found for '
        '${DateFormat('yyyy-MM-dd').format(date)}; skipping sync',
      );
      return;
    }

    await apiPublished.post('stock/insert_stock_institutional_batch', {
      'table_name': TableNames.stockInstitutional,
      'stocks': result,
    });
  }

  Future<List<ModelInstitutional>> selectStockInstitutional(
    DateTime date,
  ) async {
    try {
      return await _institutionalsRepository.readDate(date);
    } catch (e, st) {
      logger.e('selectStockInstitutional failed: $e', stackTrace: st);
      rethrow;
    }
  }

  Future<void> loadFuturesInstitutional(DateTime date) async {
    final dateStr =
        "${date.year}/${padIntValue(date.month)}/${padIntValue(date.day)}";

    final url =
        "https://www.taifex.com.tw/cht/3/futContractsDateDown"
        "?queryStartDate=$dateStr"
        "&queryEndDate=$dateStr";

    final response = await _fetchReport({'url': url, 'method': 'GET'});

    try {
      final csvText = response['data'];
      List<String> lines = csvText.split(RegExp(r'\r?\n'));
      lines.removeAt(0); // 移除標題行

      List<Map<String, dynamic>> result = [];

      for (final line in lines) {
        final cols = line.split(',');

        if (cols.length < 15) continue;

        result.add({
          "date": DateFormat('yyyy-MM-dd').format(date),
          "product_name": cols[1],
          "identity_type": cols[2],
          "trade_long_qty": cols[3],
          "trade_long_amount": cols[4],
          "trade_short_qty": cols[5],
          "trade_short_amount": cols[6],
          "trade_net_qty": cols[7],
          "trade_net_amount": cols[8],
          "oi_long_qty": cols[9],
          "oi_long_amount": cols[10],
          "oi_short_qty": cols[11],
          "oi_short_amount": cols[12],
          "oi_net_qty": cols[13],
          "oi_net_amount": cols[14],
        });
      }
      if (result.isNotEmpty) {
        await api.post('stock/insert_futures_institutional_batch', {
          'table_name': TableNames.futuresInstitutional,
          'futures': result,
        });
      }
    } catch (ex) {
      logger.e(ex);
    }
  }

  Future<void> insertFuturesToSupabase(DateTime date) async {
    final result = await api.post('stock/select_futures_institutional', {
      'date': DateFormat('yyyy-MM-dd').format(date),
    });

    await apiPublished.post('stock/insert_futures_institutional_batch', {
      'table_name': TableNames.futuresInstitutional,
      'futures': result,
    });
  }

  Future<List<ModelFuture>> selectFutures(DateTime date) async {
    final rows = await _futuresRepository.readComparison(
      date,
      lookbackDays: _maxFuturesLookbackDays,
    );
    return ModelStockFutures.project(
      current: rows.current,
      previous: rows.previous,
    );
  }

  Future<bool> isDataExist(DateTime date, String type) async {
    final result = await api.post('stock/check_stock_date', {
      'table_name': TableNames.stockDate,
      'date': date.toUtc().toIso8601String(),
      'type': type,
    });
    return result["status"] == true;
  }

  Future<List<ModelStock>> getByDateMac(DateTime date) async {
    final result = await api.post('stock/select_stock_daily_price_by_date', {
      'table_name': TableNames.stockDailyPrice,
      'date': DateTime.utc(date.year, date.month, date.day).toIso8601String(),
      'traded_number': 20000000,
    });

    return result.map<ModelStock>((row) => ModelStock.fromJson(row)).toList();
  }

  Future<DateTime?> getLatestDateMac() async {
    final result = await api.post('stock/select_latest_stock_date', {
      'table_name': TableNames.stockDate,
      'type': Source.updateStockTechnicalForDate,
    });
    if (result["date"] == null) {
      return null;
    }
    return tryParseDateTimeValue(result["date"]);
  }

  Future<List<ModelStock>> getSimpleStrategy(String level) async {
    try {
      // 1️⃣ 找最新日期
      final latestDate = await getLatestDateMac();
      if (latestDate == null) {
        return [];
      }

      // 2️⃣ 抓該日全部股票
      List<ModelStock> allStocks = await getByDateMac(latestDate);

      /*close >= high20	今日收盤突破過去 20 日高點 → 剛起漲
        volume >= vol5*1.5	成交量放大 → 市場有力道
        pct_change >= 2	當日漲幅 >2% → 明顯起漲
        ma5 >= ma20	均線多頭排列 → 趨勢向上*/
      List<ModelStock> risingStocks = filterRisingStocks(allStocks);

      // 4️⃣ 合併（避免重複）
      Map<String, ModelStock> map = {
        for (var s in risingStocks) s.securityCode: s,
      };

      try {
        List<ModelStock>? apiStocks = await fetchStocksFromApiMac(latestDate);
        if (apiStocks != null && apiStocks.isNotEmpty) {
          for (var s in apiStocks) {
            s.securityName = "API: ${s.securityName}";
            s.level = level;
            map.putIfAbsent("API: ${s.securityCode}", () => s);
          }
        }
      } catch (ex) {
        logger.e(ex);
      }

      // 👉 下一步：量化排序
      List<ModelStock> ranked = _rankStocks(allStocks);

      for (var s in ranked.take(200)) {
        map.putIfAbsent(s.securityCode, () => s);
      }

      stocks = map.values.toList();
      for (final stock in stocks) {
        stock.origin = StockDataOrigin.backend;
      }
      return stocks;
    } catch (ex, stackTrace) {
      logger.e(stackTrace);
      // 1️⃣ 找最新日期
      return getSimpleStrategySupabase("$level (lost server)");
    }
  }

  Future<List<ModelStock>> getSimpleStrategyForDate(DateTime date) async {
    return fetchStocksFromApi(date);
  }

  Future<List<ModelStock>> getSimpleStrategySupabase(String level) async {
    // Read the newest date and its content together, avoiding a second request
    // and a date/content race while the cloud snapshot is being updated.
    final apiStocks = await _predictionsRepository.readLatest();
    Map<String, ModelStock> map = {};
    for (var s in apiStocks) {
      s.securityName = "API: ${s.securityName}";
      s.level = level;
      map.putIfAbsent("API: ${s.securityCode}", () => s);
    }

    stocks = map.values.toList();
    return stocks;
  }

  Future<List<ModelStock>?> fetchStocksFromApiMac(DateTime date) async {
    // 檢查同一天是否已經有資料
    final existing = await api.post('stock/select_stock_predicted', {
      'table_name': TableNames.stockPredicted,
      'date': date.toUtc().toIso8601String(),
    });
    if (existing["data"] == null) {
      //api.post('stock/update_model', {});
      return null;
    }
    return ModelStockPredictions.decode(
      existing['data'] as List,
      origin: StockDataOrigin.backend,
    );
  }

  Future<List<ModelStock>> fetchStocksFromApi(DateTime date) =>
      _predictionsRepository.readDate(date);

  List<ModelStock> _rankStocks(List<ModelStock> list) =>
      ModelStockStrategy.rankInPlace(list);

  List<ModelStock> filterRisingStocks(List<ModelStock> stocks) =>
      ModelStockStrategy.rising(stocks);

  Future<void> _calculateTechnicalIndicators(DateTime date) async {
    const batch = 500;
    /*ma5           → 5日均線
      ma20          → 20日均線
      high20        → 過去20日最高收盤價
      pctChange     → 當日漲幅 %
      vol5        → 最近5日平均成交量*/
    final result = await api.post('stock/select_stock_quantitative_count', {
      'table_name': TableNames.stockDailyPrice,
      'date': date.toUtc().toIso8601String(),
    });
    final remaining = tryParseNumValue(result['count']);
    if (remaining is! int || remaining < 0) {
      throw const FormatException('Invalid stock indicator count');
    }
    // Market inputs were verified before entering. Zero missing rows still
    // permits a completion marker, with no technical calculation request.
    final int stocksLength = (remaining / batch).ceil();
    for (int i = 0; i < stocksLength; i++) {
      await api.post('stock/update_stock_technical_for_date', {
        'p_date': date.toUtc().toIso8601String(),
        'p_start': 1,
        'p_end': i == stocksLength - 1 ? remaining - i * batch : batch,
      });
    }
    await api.post('stock/insert_stock_date_batch', {
      'table_name': TableNames.stockDate,
      'stocks': [
        {
          'date': date.toUtc().toIso8601String(),
          'type': Source.updateStockTechnicalForDate,
        },
      ],
    });
  }

  Future<void> _publishTechnicalMarker(DateTime date) async {
    await apiPublished.post('stock/insert_stock_date_batch', {
      'table_name': TableNames.stockDate,
      'stocks': [
        {
          'date': date.toUtc().toIso8601String(),
          'type': Source.updateStockTechnicalForDate,
        },
      ],
    });
  }

  Future<bool> _waitForModelTraining({String? predictionDate}) async {
    final deadline = DateTime.now().add(_modelTrainingTimeout);

    while (DateTime.now().isBefore(deadline)) {
      final response = await api.get('stock/model_training_status');
      if (predictionDate != null &&
          response['prediction_date'] != predictionDate) {
        throw StateError(
          'Stock training status does not match the selected date',
        );
      }
      final status = parseOptionalStringValue(response['status']);

      if (status == 'succeeded') return true;
      if (status == 'no_data' && predictionDate != null) return false;
      if (status == 'failed') {
        throw StateError('Model training failed');
      }
      if (status != 'training') {
        throw StateError('Unexpected model training status: $status');
      }

      await Future<void>.delayed(_modelTrainingPollInterval);
    }

    throw TimeoutException(
      'Model training did not finish within '
      '${_modelTrainingTimeout.inMinutes} minutes',
    );
  }

  Future<void> insertFromApi(List<ModelStock> stocks, DateTime date) async {
    // Ask the destination backend, not the separate model-training endpoint.
    final existing = await apiPublished.post('stock/select_stock_predicted', {
      'table_name': TableNames.stockPredicted,
      'date': date.toUtc().toIso8601String(),
      'exists_only': true,
    });
    final exists = existing['exists'];
    if (exists is! bool) {
      throw const FormatException(
        'Invalid stock prediction existence response',
      );
    }
    if (exists) return;

    await apiPublished.post('stock/insert_stock_predicted', {
      'table_name': TableNames.stockPredicted,
      'date': date.toUtc().toIso8601String(),
      'data': stocks.map((stock) => stock.toJsonPred()).toList(),
    });
  }
}
