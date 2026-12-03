import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/stock/service_stock.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';

void main() {
  test(
    'stock proxy failures identify the source and never insert a marker',
    () async {
      final saved = api;
      addTearDown(() => api = saved);
      final paths = <String>[];
      api = ServiceApi(
        'http://localhost',
        client: MockClient((request) async {
          paths.add(request.url.path);
          final body = jsonDecode(request.body) as Map;
          if (request.url.path == '/stock/check_stock_date') {
            return http.Response('{"status":false}', 200);
          }
          expect(
            Uri.parse(body['url'] as String).queryParameters['type'],
            'ALLBUT0999',
          );
          return http.Response(
            '{"status":"error","message":"upstream unavailable"}',
            200,
          );
        }),
      );
      await expectLater(
        ServiceStock().loadRawDataTWSE(DateTime.utc(2026, 12, 2)),
        throwsA(
          isA<ServiceApiException>().having(
            (error) => error.message,
            'source',
            contains('www.twse.com.tw'),
          ),
        ),
      );
      expect(paths, ['/stock/check_stock_date', '/event/get_url_data']);
    },
  );

  test('a slow report can override the short ordinary API timeout', () async {
    final service = ServiceApi(
      'http://localhost',
      timeout: const Duration(milliseconds: 1),
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response('{"status":"ok"}', 200);
      }),
    );
    expect(
      await service.post(
        'report',
        {},
        requestTimeout: const Duration(seconds: 1),
      ),
      {'status': 'ok'},
    );
    await expectLater(
      service.post('ordinary', {}),
      throwsA(isA<ServiceApiException>()),
    );
  });
}
