import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_page.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late List<Map<String, dynamic>> response;
  late List<Uri> requests;
  late List<({int offset, int limit})> pages;
  var active = true;
  var cancelOnResponse = false;
  setUp(() {
    active = true;
    cancelOnResponse = false;
    requests = [];
    pages = [];
    response = [
      {
        'id': 'old',
        'name': 'Old memory',
        'start_date': '2026-01-01T08:00:00Z',
        'country': 'TW',
      },
    ];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request.url);
        if (cancelOnResponse) active = false;
        var returnedRows = response;
        if (request.method == 'POST' && request.url.path.contains('/rpc/')) {
          final payload = (jsonDecode(request.body) as Map)['payload'] as Map;
          final limit = payload['inputlimit'] as int?;
          final offset = payload['inputoffset'] as int? ?? 0;
          if (limit != null) {
            pages.add((offset: offset, limit: limit));
            returnedRows = response.skip(offset).take(limit).toList();
          }
        }
        return http.Response(
          jsonEncode(returnedRows),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    supabase = client;
  });
  tearDown(() => client.dispose());

  test('cancelled history checks skip all network requests', () async {
    active = false;
    final service = ServiceEvent();
    expect(
      await service.hasEventsBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        storageLocation: DataStorageLocation.cloud,
        shouldContinue: () => active,
      ),
      isFalse,
    );
    expect(
      await service.latestEventDateBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        storageLocation: DataStorageLocation.cloud,
        shouldContinue: () => active,
        onLatestEvent: (_) => fail('Cancelled preview'),
      ),
      isNull,
    );
    expect(requests, isEmpty);
  });
  test(
    'cancellation while resolving storage skips the history request',
    () async {
      final pending = ServiceEvent().latestEventDateBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        storageLocation: DataStorageLocation.cloud,
        shouldContinue: () => active,
        onLatestEvent: (_) => fail('Cancelled preview'),
      );
      active = false;
      expect(await pending, isNull);
      expect(requests, isEmpty);
    },
  );
  test(
    'late latest-history responses do not publish previews and can retry',
    () async {
      cancelOnResponse = true;
      var previews = 0;
      final service = ServiceEvent();
      Future<DateTime?> read() => service.latestEventDateBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        storageLocation: DataStorageLocation.cloud,
        shouldContinue: () => active,
        onLatestEvent: (_) => previews++,
      );
      expect(await read(), isNull);
      expect(previews, 0);
      expect(requests, hasLength(1));
      active = true;
      cancelOnResponse = false;
      expect(await read(), isNotNull);
      expect(previews, 1);
    },
  );
  test(
    'late history-availability responses are discarded and can retry',
    () async {
      cancelOnResponse = true;
      final service = ServiceEvent();
      Future<bool> read() => service.hasEventsBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        storageLocation: DataStorageLocation.cloud,
        shouldContinue: () => active,
      );
      expect(await read(), isFalse);
      expect(requests, hasLength(1));
      active = true;
      cancelOnResponse = false;
      expect(await read(), isTrue);
    },
  );

  test(
    'explicit cloud mode loads memory without opening the local DB',
    () async {
      final rows = await ServiceEvent().getEvents(
        tableName: TableNames.memoryTrace,
        inputUser: 'owner@example.com',
        storageLocation: DataStorageLocation.cloud,
      );
      expect(rows!.single.id, 'old');
      expect(requests.single.path, endsWith('/rpc/get_filtered_memory_trace'));
    },
  );

  test('cloud older-history checks also bypass the local DB', () async {
    final exists = await ServiceEvent().hasEventsBefore(
      tableName: TableNames.memoryTrace,
      before: DateTime(2026, 10),
      inputUser: 'owner@example.com',
      storageLocation: DataStorageLocation.cloud,
    );
    expect(exists, true);
    expect(requests.single.queryParameters['account'], 'eq.owner@example.com');
  });

  test('cloud fallback-date lookup also bypasses the local DB', () async {
    final latest = await ServiceEvent().latestEventDateBefore(
      tableName: TableNames.memoryTrace,
      before: DateTime(2026, 10),
      inputUser: 'owner@example.com',
      storageLocation: DataStorageLocation.cloud,
    );
    expect(latest, DateTime.utc(2026, 1, 1, 8).toLocal());
    expect(requests.single.queryParameters['account'], 'eq.owner@example.com');
  });

  test(
    'recommendations stay cloud-backed despite a local personal mode',
    () async {
      final rows = await ServiceEvent().getEvents(
        tableName: TableNames.recommendPlaces,
        inputUser: 'owner@example.com',
        storageLocation: DataStorageLocation.local,
      );
      expect(rows!.single.id, 'old');
      expect(
        requests.single.path,
        endsWith('/rpc/get_filtered_recommended_attractions'),
      );
    },
  );

  test(
    'fallback query provides a summary preview without an extra request',
    () async {
      EventItem? preview;
      final date = await ServiceEvent().latestEventDateBefore(
        tableName: TableNames.memoryTrace,
        before: DateTime(2026, 10),
        onLatestEvent: (event) => preview = event,
      );
      expect(preview?.id, 'old');
      expect(preview?.name, 'Old memory');
      expect(date, DateTime.utc(2026, 1, 1, 8).toLocal());
      expect(preview?.startDate, date);
      expect(requests.length, 1);
      final columns = requests.single.queryParameters['select']!.split(',');
      expect(
        columns,
        containsAll(['id', 'name', 'start_date', 'city', 'location']),
      );
      expect(columns, isNot(contains('master_graph_url')));
      expect(columns, isNot(contains('sub_events')));
      expect(requests.single.queryParameters['limit'], '1');
    },
  );

  test('date-only lookup retains the lightweight select', () async {
    response = [
      {'start_date': '2026-01-01T08:00:00Z'},
    ];
    await ServiceEvent().latestEventDateBefore(
      tableName: TableNames.memoryTrace,
      before: DateTime(2026, 10),
    );
    expect(requests.single.queryParameters['select'], 'start_date');
  });

  test('empty fallback does not publish a fake or empty record', () async {
    response = [];
    var callbacks = 0;
    final date = await ServiceEvent().latestEventDateBefore(
      tableName: TableNames.memoryTrace,
      before: DateTime(2026, 10),
      onLatestEvent: (_) => callbacks++,
    );
    expect(date, null);
    expect(callbacks, 0);
    expect(requests.length, 1);
  });
}
