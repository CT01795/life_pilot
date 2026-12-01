import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/stock/model_stock.dart';
import 'package:life_pilot/stock/service_stock.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';

void main() {
  for (final scenario in [
    'complete',
    'repair',
    'still missing',
    'unavailable',
    'weekend',
    'holiday',
  ]) {
    test('selected stock date: $scenario', () async {
      final savedApi = api;
      final savedWriter = apiSupabase;
      addTearDown(() {
        api = savedApi;
        apiSupabase = savedWriter;
      });
      final steps = <String>[];
      final statusReads = <String, int>{};
      ServiceApi backend(String target) => ServiceApi(
        'https://$target.example.com',
        client: MockClient((request) async {
          final path = request.url.pathSegments.last;
          steps.add('$target:$path');
          final Map<String, dynamic> result;
          if (path == 'selected_date_status' || path == 'reset_selected_date') {
            expect(jsonDecode(request.body), {
              'date': '2026-10-28',
              'target': target,
            });
          }
          switch (path) {
            case 'selected_date_status':
              final count = statusReads.update(
                target,
                (n) => n + 1,
                ifAbsent: () => 1,
              );
              if (scenario == 'unavailable' && target == 'published') {
                return http.Response('{}', 503);
              }
              result = {
                'inputs_complete':
                    scenario == 'complete' ||
                    (count == 1
                        ? target == 'training'
                        : scenario != 'still missing'),
                'prediction_ready': count == 1 || count == 3,
              };
            case 'reset_selected_date':
              result = {
                'status': scenario == 'holiday' ? 'no_trading_data' : 'ok',
              };
            case 'update_model_for_date':
              expect(jsonDecode(request.body), {
                'prediction_date': '2026-10-28',
              });
              result = {'status': 'ok'};
            case 'model_training_status':
              result = {'status': 'succeeded', 'prediction_date': '2026-10-28'};
            default:
              fail('Unexpected stock request: $path');
          }
          return http.Response(jsonEncode(result), 200);
        }),
      );
      api = backend('training');
      apiSupabase = backend('published');
      final run = _RepairService(steps).runSelectedDate(
        DateTime(2026, 10, scenario == 'weekend' ? 31 : 28, 23),
      );
      if (scenario == 'unavailable') {
        await expectLater(run, throwsA(isA<ServiceApiException>()));
      } else {
        expect(await run, ['complete', 'repair'].contains(scenario));
      }
      if (scenario == 'weekend') {
        expect(steps, isEmpty);
        return;
      }
      expect(steps.take(2), [
        'training:selected_date_status',
        'published:selected_date_status',
      ]);
      if (scenario == 'complete' || scenario == 'unavailable') {
        expect(steps, hasLength(2));
        return;
      }
      if (scenario == 'holiday') {
        expect(steps.skip(2), ['training:reset_selected_date']);
        return;
      }
      expect(steps.skip(2).take(8), [
        'training:reset_selected_date',
        'published:reset_selected_date',
        'twse prices',
        'tpex prices',
        'twse institutional',
        'tpex institutional',
        'futures',
        'training:selected_date_status',
      ]);
      expect(
        steps.skip(10),
        scenario == 'still missing'
            ? isEmpty
            : [
                'sync institutional',
                'sync futures',
                'published:selected_date_status',
                'calculate',
                'training:update_model_for_date',
                'training:model_training_status',
                'read prediction',
                'publish prediction',
                'published:selected_date_status',
              ],
      );
    });
  }
}

class _RepairService extends ServiceStock {
  final List<String> steps;
  _RepairService(this.steps);

  void _record(DateTime day, String step) {
    expect(day, DateTime.utc(2026, 10, 28));
    steps.add(step);
  }

  @override
  Future<void> loadRawDataTWSE(DateTime date) async =>
      _record(date, 'twse prices');
  @override
  Future<void> loadRawDataOTC(DateTime date) async =>
      _record(date, 'tpex prices');
  @override
  Future<void> loadStockInstitutionalTWSE(DateTime date) async =>
      _record(date, 'twse institutional');
  @override
  Future<void> loadStockInstitutionalOTC(DateTime date) async =>
      _record(date, 'tpex institutional');
  @override
  Future<void> loadFuturesInstitutional(DateTime date) async =>
      _record(date, 'futures');
  @override
  Future<void> insertStockInstitutionalToSupabase(DateTime date) async =>
      _record(date, 'sync institutional');
  @override
  Future<void> insertFuturesToSupabase(DateTime date) async =>
      _record(date, 'sync futures');
  @override
  Future<void> quantitativeCalculation(
    int batch,
    DateTime date, {
    bool runModel = true,
  }) async {
    expect(runModel, isFalse);
    _record(date, 'calculate');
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
  Future<void> insertFromApi(List<ModelStock> stocks, DateTime date) async =>
      _record(date, 'publish prediction');
}
