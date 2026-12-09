import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:life_pilot/stock/service_stock.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';

class _Transport extends http.BaseClient {
  _Transport(this.exchange, {this.unauthorized = false});
  final bool exchange;
  final bool unauthorized;
  final attempts = <List<dynamic>>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body =
        jsonDecode(utf8.decode(await request.finalize().toBytes())) as Map;
    if (request.url.path == '/event/get_url_data') {
      final rows = List.generate(
        201,
        (i) => exchange
            ? ['${1000 + i}', '測試']
            : <Object>['${1000 + i}', '測試', ...List.filled(22, '0')],
      );
      final report = exchange
          ? {
              'stat': 'OK',
              'fields': ['證券代號', '證券名稱'],
              'data': rows,
            }
          : {
              'tables': [
                {'data': rows},
              ],
            };
      return _response({'status': 'ok', 'data': jsonEncode(report)});
    }
    expect(request.url.path, '/stock/insert_stock_institutional_batch');
    expect(request.persistentConnection, isFalse);
    attempts.add(body['stocks'] as List);
    if (unauthorized) return _response({'detail': 'unauthorized'}, 401);
    if (attempts.length == 1) {
      throw http.ClientException(
        'Connection closed before full header was received',
      );
    }
    return _response({'status': 'ok'});
  }

  http.StreamedResponse _response(Object body, [int status = 200]) =>
      http.StreamedResponse(
        Stream.value(utf8.encode(jsonEncode(body))),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

void main() {
  for (final twse in [true, false]) {
    test(
      '${twse ? "TWSE" : "TPEx"} retries interrupted upload and continues remaining batches',
      () async {
        final saved = api;
        addTearDown(() => api = saved);
        final transport = _Transport(twse);
        api = ServiceApi('http://localhost', client: transport);
        final service = ServiceStock();
        if (twse) {
          await service.loadStockInstitutionalTWSE(DateTime.utc(2026, 12, 8));
        } else {
          await service.loadStockInstitutionalOTC(DateTime.utc(2026, 12, 8));
        }
        expect(transport.attempts.map((batch) => batch.length), [
          100,
          100,
          100,
          1,
        ]);
        expect(transport.attempts[1], transport.attempts[0]);
        expect(
          transport.attempts
              .skip(1)
              .expand((batch) => batch)
              .map((row) => row['stock_no'])
              .toSet(),
          hasLength(201),
        );
      },
    );
  }
  test('authorization failure stops immediately without retry', () async {
    final saved = api;
    addTearDown(() => api = saved);
    final transport = _Transport(true, unauthorized: true);
    api = ServiceApi('http://localhost', client: transport);
    await expectLater(
      ServiceStock().loadStockInstitutionalTWSE(DateTime.utc(2026, 12, 8)),
      throwsA(isA<ServiceApiException>()),
    );
    expect(transport.attempts, hasLength(1));
  });
}
