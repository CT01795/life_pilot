import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/stock/model_stock.dart';
import 'package:life_pilot/stock/service_stock.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';

const _date = '2026-10-28';
final _day = DateTime.utc(2026, 10, 28);

void main() {
  for (final daily in [true, false]) {
    for (final scenario in [
      'complete',
      'repair',
      'resume repair',
      'missing technical marker',
      'website missing TWSE',
      'website missing TPEx',
      'download missing quotes',
      'download missing institutional',
      'missing futures',
      'publish only',
      'unavailable',
      'weekend',
      'holiday',
    ]) {
      test('${daily ? "daily" : "selected"}: $scenario', () async {
        final savedApi = api;
        final savedWriter = apiPublished;
        addTearDown(() {
          api = savedApi;
          apiPublished = savedWriter;
        });
        final job = _StockJob(scenario);
        api = job.backend('training');
        apiPublished = job.backend('published');

        final day = scenario == 'weekend' ? DateTime.utc(2026, 10, 31) : _day;
        final run = () async {
          if (daily) {
            await job.updateDailyStockDate(day);
            return null;
          }
          return job.runSelectedDate(day);
        }();
        if (scenario.startsWith('website') || scenario == 'unavailable') {
          await expectLater(run, throwsA(isA<ServiceApiException>()));
        } else if (scenario.startsWith('download')) {
          await expectLater(run, throwsStateError);
        } else if (daily) {
          await run;
        } else {
          expect(await run, !['weekend', 'holiday'].contains(scenario));
        }

        const inspect = [
          'training:selected_date_status',
          'published:selected_date_status',
        ];
        const verify = 'training:selected_date_status';
        const reset = 'training:reset_selected_date';
        const quotes = ['twse prices', 'tpex prices', verify];
        const institutional = [
          'twse institutional',
          'tpex institutional',
          verify,
        ];
        const copy = [
          'sync institutional',
          'sync futures',
          'published:selected_date_status',
        ];
        const publish = [
          'read prediction',
          'publish prediction',
          'published:selected_date_status',
          'published:insert_stock_date_batch',
        ];
        final expected = switch (scenario) {
          'complete' || 'unavailable' => inspect,
          'weekend' => <String>[],
          'holiday' ||
          'website missing TWSE' ||
          'website missing TPEx' => [...inspect, reset],
          'download missing quotes' => [...inspect, reset, ...quotes],
          'download missing institutional' => [
            ...inspect,
            reset,
            ...quotes,
            ...institutional,
          ],
          'missing futures' => [...inspect, 'futures', verify, ...copy],
          'publish only' => [...inspect, ...publish],
          'missing technical marker' => [
            ...inspect,
            'training:select_stock_quantitative_count',
            'training:insert_stock_date_batch',
          ],
          'resume repair' => [
            ...inspect,
            'published:reset_selected_date',
            ...copy,
            'training:select_stock_quantitative_count',
            'training:update_stock_technical_for_date',
            'training:insert_stock_date_batch',
            'training:update_model_for_date',
            'training:model_training_status',
            ...publish,
          ],
          'repair' => [
            ...inspect,
            reset,
            ...quotes,
            ...institutional,
            'futures',
            verify,
            'published:reset_selected_date',
            ...copy,
            'training:select_stock_quantitative_count',
            'training:update_stock_technical_for_date',
            'training:insert_stock_date_batch',
            'training:update_model_for_date',
            'training:model_training_status',
            ...publish,
          ],
          _ => throw StateError(scenario),
        };
        expect(job.steps, expected);
      });
    }
  }
}

class _StockJob extends ServiceStock {
  _StockJob(this.scenario) {
    final startsComplete = [
      'complete',
      'missing futures',
      'publish only',
      'unavailable',
      'resume repair',
      'missing technical marker',
    ].contains(scenario);
    quotes = market = technical = prediction = startsComplete;
    futures = startsComplete && scenario != 'missing futures';
    if (scenario == 'resume repair') {
      technical = prediction = false;
      repairPending = true;
    }
    if (scenario == 'missing technical marker') technical = false;
    publishedInputs = scenario != 'missing futures';
    publishedPrediction = publishedTechnical = scenario != 'publish only';
  }

  final String scenario;
  final steps = <String>[];
  late bool quotes, market, technical, prediction, futures;
  bool repairPending = false;
  late bool publishedInputs, publishedPrediction, publishedTechnical;

  ServiceApi backend(String target) => ServiceApi(
    'https://$target.example.com',
    client: MockClient((request) async {
      final route = request.url.pathSegments.last;
      steps.add('$target:$route');
      final payload = request.body.isEmpty ? null : jsonDecode(request.body);
      final training = target == 'training';
      if (route == 'selected_date_status' || route == 'reset_selected_date') {
        expect(payload, {'date': _date, 'target': target});
      }

      final Map<String, Object?> result;
      switch (route) {
        case 'selected_date_status':
          if (scenario == 'unavailable' && !training) {
            return http.Response('{}', 503);
          }
          result = {
            'closing_prices_complete': training ? quotes : publishedInputs,
            'market_inputs_complete': training ? market : publishedInputs,
            'inputs_complete': training ? market && futures : publishedInputs,
            'technical_ready': training ? technical : publishedTechnical,
            'market_repair_pending': training && repairPending,
            'prediction_ready': training ? prediction : publishedPrediction,
          };
        case 'reset_selected_date':
          if (training && scenario.startsWith('website')) {
            return http.Response('{"detail":"Missing closing quotes"}', 503);
          }
          if (training && scenario == 'holiday') {
            return http.Response('{"status":"no_trading_data"}', 200);
          }
          if (training) {
            quotes = market = technical = prediction = futures = false;
            repairPending = true;
          } else {
            publishedInputs = publishedPrediction = publishedTechnical = false;
          }
          result = {'status': 'ok'};
        case 'select_stock_quantitative_count':
          expect(training && quotes && market && futures && !technical, isTrue);
          result = {'count': scenario == 'missing technical marker' ? 0 : 9};
        case 'update_stock_technical_for_date':
          expect(payload, {
            'p_date': _day.toIso8601String(),
            'p_start': 1,
            'p_end': 9,
          });
          result = {'status': 'ok'};
        case 'insert_stock_date_batch':
          expect(payload['stocks'], [
            {
              'date': _day.toIso8601String(),
              'type': 'update_stock_technical_for_date',
            },
          ]);
          if (training) {
            technical = true;
            repairPending = false;
          } else {
            publishedTechnical = true;
          }
          result = {'status': 'ok'};
        case 'update_model_for_date':
          expect(payload, {'prediction_date': _date});
          expect(technical, isTrue);
          prediction = true;
          result = {'status': 'ok'};
        case 'model_training_status':
          result = {'status': 'succeeded', 'prediction_date': _date};
        default:
          fail('Unexpected stock request: $target:$route');
      }
      return http.Response(jsonEncode(result), 200);
    }),
  );

  void _record(DateTime date, String step) {
    expect(date, _day);
    steps.add(step);
  }

  @override
  Future<void> loadRawDataTWSE(DateTime date) async =>
      _record(date, 'twse prices');
  @override
  Future<void> loadRawDataOTC(DateTime date) async {
    _record(date, 'tpex prices');
    quotes = scenario != 'download missing quotes';
  }

  @override
  Future<void> loadStockInstitutionalTWSE(DateTime date) async =>
      _record(date, 'twse institutional');
  @override
  Future<void> loadStockInstitutionalOTC(DateTime date) async {
    _record(date, 'tpex institutional');
    market = scenario != 'download missing institutional';
  }

  @override
  Future<void> loadFuturesInstitutional(DateTime date) async {
    _record(date, 'futures');
    futures = true;
  }

  @override
  Future<void> insertStockInstitutionalToSupabase(DateTime date) async =>
      _record(date, 'sync institutional');
  @override
  Future<void> insertFuturesToSupabase(DateTime date) async {
    _record(date, 'sync futures');
    publishedInputs = true;
  }

  @override
  Future<List<ModelStock>?> fetchStocksFromApiMac(DateTime date) async {
    _record(date, 'read prediction');
    return [
      ModelStock.fromJson({
        'date': date.toIso8601String(),
        'security_code': '2330',
        'security_name': 'TSMC',
        'closing_price': 100,
      }),
    ];
  }

  @override
  Future<void> insertFromApi(List<ModelStock> stocks, DateTime date) async {
    _record(date, 'publish prediction');
    publishedPrediction = true;
  }
}
