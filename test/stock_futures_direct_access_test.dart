import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/stock/repository_stock_futures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late SupabaseClient client;
  late RepositoryStockFutures repository;
  late List<http.Request> requests;
  dynamic response;
  var status = 200;
  setUp(() {
    requests = [];
    response = {'current': [], 'previous': []};
    status = 200;
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-public-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(response),
          status,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    repository = RepositoryStockFutures(client: client);
  });
  tearDown(() => client.dispose());

  test('comparison sends the selected day and 14-day lookback once', () async {
    final result = await repository.readComparison(
      DateTime(2026, 10, 28, 23, 59),
      lookbackDays: 14,
    );
    expect(result.current, isEmpty);
    expect(result.previous, isEmpty);
    expect(
      requests.single.url.path,
      '/rest/v1/rpc/get_stock_futures_comparison',
    );
    expect(jsonDecode(requests.single.body), {
      'p_day': '2026-10-28',
      'p_lookback_days': 14,
    });
  });

  test('comparison preserves product and identity ordering', () async {
    response = {
      'current': [
        {'product_name': '電子期貨', 'identity_type': 'b'},
        {'product_name': '臺股期貨', 'identity_type': 'b'},
        {'product_name': '小型臺指期貨', 'identity_type': 'a'},
        {'product_name': '臺股期貨', 'identity_type': 'a'},
      ],
      'previous': [],
    };
    final rows = (await repository.readComparison(
      DateTime(2026, 10, 28),
      lookbackDays: 14,
    )).current;
    expect(
      rows.map((row) => '${row['product_name']}:${row['identity_type']}'),
      ['臺股期貨:a', '臺股期貨:b', '小型臺指期貨:a', '電子期貨:b'],
    );
  });

  test('permission errors propagate without a Render fallback', () async {
    status = 403;
    response = {'code': '42501', 'message': 'permission denied'};
    await expectLater(
      repository.readComparison(DateTime(2026, 10, 28), lookbackDays: 14),
      throwsA(isA<PostgrestException>()),
    );
    expect(requests, hasLength(1));
  });
}
