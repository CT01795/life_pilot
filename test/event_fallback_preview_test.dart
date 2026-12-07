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
            request.url.path.endsWith('/get_my_memory_browser_detail')
                ? {
                    ...row,
                    'description': 'Full detail',
                    'sub_events': [
                      {'name': 'Child'},
                    ],
                  }
                : request.url.path.endsWith(
                    '/get_my_memory_browser_thumbnail_page',
                  )
                ? {
                    'events': rows,
                    'has_more': !empty,
                    'city_counts': empty ? {} : {'Taipei': 2},
                    'total': empty ? 0 : 2,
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

  test('memory list reads summaries and detail only when requested', () async {
    final service = ServiceEvent();
    final page = await service.browseMemories(
      owner: 'owner@example.com',
      storage: DataStorageLocation.cloud,
      labels: (free: 'Free', pay: 'Pay', indoor: 'Indoor', outdoor: 'Outdoor'),
      keywords: '',
      from: DateTime(2026, 10),
      to: DateTime(2026, 11),
      limit: 20,
      offset: 5,
    );
    expect(page.events.single.id, 'old');
    expect(page.hasMore, isTrue);
    expect(page.total, 2);
    expect(page.cities, {'Taipei': 2});
    expect(page.events.single.subEvents, isEmpty);
    expect(
      requests.single.url.path,
      endsWith('/rpc/get_my_memory_browser_thumbnail_page'),
    );
    expect(jsonDecode(requests.single.body)['p_offset'], 5);
    final detail = await service.readMemoryDetail(
      owner: 'owner@example.com',
      storage: DataStorageLocation.cloud,
      id: 'old',
    );
    expect(
      requests.last.url.path,
      endsWith('/rpc/get_my_memory_browser_detail'),
    );
    expect(detail.description, 'Full detail');
    expect(detail.subEvents.single.name, 'Child');
  });

  test('empty memory list has no fake row or follow-up request', () async {
    empty = true;
    final page = await ServiceEvent().browseMemories(
      owner: 'owner@example.com',
      storage: DataStorageLocation.cloud,
      labels: (free: 'Free', pay: 'Pay', indoor: 'Indoor', outdoor: 'Outdoor'),
      keywords: '',
      offset: 0,
      from: DateTime(2026, 10),
      to: DateTime(2026, 11),
      limit: 20,
    );
    expect(page.events, isEmpty);
    expect(page.hasMore, isFalse);
    expect(page.total, 0);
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
