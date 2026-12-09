import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/stock/model_stock.dart';
import 'package:life_pilot/stock/service_stock.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/service/service_api.dart';

void main() {
  for (final exists in [true, false, null]) {
    test(
      'stock write uses the destination existence result: $exists',
      () async {
        final original = apiPublished;
        addTearDown(() => apiPublished = original);
        final requests = <http.Request>[];
        apiPublished = ServiceApi(
          'https://write.example.com',
          client: MockClient((request) async {
            requests.add(request);
            final response =
                request.url.path.endsWith('/select_stock_predicted')
                ? (exists == null ? {'data': []} : {'exists': exists})
                : {'status': 'ok'};
            return http.Response(jsonEncode(response), 200);
          }),
        );
        final write = ServiceStock().insertFromApi([
          ModelStock.fromJson({
            'security_code': '2330',
            'security_name': 'TSMC',
            'closing_price': 100,
          }),
        ], DateTime.utc(2026, 12, 1));
        if (exists == null) {
          await expectLater(write, throwsFormatException);
        } else {
          await write;
        }
        expect(requests, hasLength(exists == false ? 2 : 1));
        expect(requests.first.url.path, '/stock/select_stock_predicted');
        expect(jsonDecode(requests.first.body), {
          'table_name': 'stock_predicted',
          'date': '2026-12-01T00:00:00.000Z',
          'exists_only': true,
        });
        if (exists == false) {
          expect(requests.last.url.path, '/stock/insert_stock_predicted');
          expect(requests.last.url.host, requests.first.url.host);
        }
      },
    );
  }
}
