import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late List<http.Request> requests;
  const row = {'id': 'old', 'name': 'Old memory', 'start_date': '2026-01-01'};
  var empty = false;
  setUp(() {
    empty = false;
    requests = [];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        final rows = empty ? [] : [row];
        return http.Response(
          jsonEncode(
            request.url.path.endsWith('/get_my_memory_window')
                ? {
                    'events': rows,
                    'window_start': '2026-01-01',
                    'window_end': '2026-01-31',
                    'has_more': !empty,
                    'has_page_more': false,
                    'next_date': empty ? null : '2025-12-31',
                  }
                : rows,
          ),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    supabase = client;
  });
  tearDown(() => client.dispose());

  test(
    'memory window includes older rows and next date in one request',
    () async {
      final page = await ServiceEvent().getMemoryWindow(
        from: DateTime(2026, 10),
        to: DateTime(2026, 11),
        limit: 20,
        offset: 5,
        expandFallback: true,
      );
      expect(page.events.single.id, 'old');
      expect(page.hasMore, isTrue);
      expect(page.nextDate, DateTime(2025, 12, 31));
      expect(requests.single.url.path, endsWith('/rpc/get_my_memory_window'));
      expect(jsonDecode(requests.single.body), {
        'p_from': '2026-10-01',
        'p_to': '2026-11-01',
        'p_limit': 20,
        'p_offset': 5,
        'p_expand_fallback': true,
      });
    },
  );

  test('empty memory window has no fake row or follow-up request', () async {
    empty = true;
    final page = await ServiceEvent().getMemoryWindow(
      from: DateTime(2026, 10),
      to: DateTime(2026, 11),
      limit: 20,
    );
    expect(page.events, isEmpty);
    expect(page.hasMore, isFalse);
    expect(page.nextDate, isNull);
    expect(requests, hasLength(1));
  });

  test('recommendations remain cloud-backed in personal local mode', () async {
    final rows = await ServiceEvent().getEvents(
      tableName: TableNames.recommendPlaces,
      inputUser: 'owner@example.com',
      storageLocation: DataStorageLocation.local,
    );
    expect(rows!.single.id, 'old');
    expect(
      requests.single.url.path,
      endsWith('/rpc/get_filtered_recommended_attractions'),
    );
  });
}
