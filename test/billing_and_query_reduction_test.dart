import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/subscription/model_billing_cycle.dart';
import 'package:life_pilot/subscription/repository_pricing_catalog.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/feedback/service_feedback.dart';
import 'package:life_pilot/utils/supabase.dart';

Future<void> signIn(
  SupabaseClient client, {
  String id = 'owner',
  String email = 'one@example.com',
}) => client.auth.setInitialSession(
  jsonEncode({
    'access_token': 'token-$id',
    'token_type': 'bearer',
    'user': {
      'id': id,
      'email': email,
      'app_metadata': {},
      'user_metadata': {},
      'aud': 'authenticated',
      'created_at': '2026-01-01T00:00:00Z',
    },
  }),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SupabaseClient client;
  late List<http.Request> requests;
  Object? response;
  var pricingMissing = false;
  Completer<void>? gate;
  var time = DateTime(2026, 11, 2);
  setUp(() async {
    requests = [];
    pricingMissing = false;
    gate = null;
    response = {
      'versions': [
        {'id': 'v', 'billing_cycle': 'month', 'quarterly_price_twd': 99},
      ],
    };
    time = DateTime(2026, 11, 2);
    client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((request) async {
        requests.add(request);
        if (pricingMissing &&
            request.url.path.endsWith('/get_pricing_catalog')) {
          return http.Response(
            '{"code":"PGRST202","message":"missing pricing catalog"}',
            404,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }
        final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
        final isExport =
            request.url.path.endsWith('export_my_cloud_data_for_local') ||
            request.url.path.endsWith('export_my_personal_excel_rows');
        var body = isExport && offset > 0 && offset != 1000
            ? []
            : (request.url.path.endsWith('export_my_cloud_data_for_local') ||
                      request.url.path.endsWith(
                        'export_my_personal_excel_rows',
                      )) &&
                  request.url.queryParameters['offset'] == '1000'
            ? [
                {
                  'table_name': 'memory_trace',
                  'id': 'last',
                  'start_date': '2029-01-01',
                },
              ]
            : response;
        if (request.url.path.endsWith('export_my_personal_excel_rows')) {
          body = (body as List)
              .map(
                (row) => {
                  'table_name': row['table_name'],
                  'record': Map<String, dynamic>.from(row as Map)
                    ..remove('table_name'),
                },
              )
              .toList();
        }
        if (gate != null) await gate!.future;
        return http.Response(
          jsonEncode(body),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    supabase = client;
    await signIn(client);
  });
  tearDown(() => client.dispose());

  test('missing pricing catalog does not query either legacy list', () async {
    pricingMissing = true;
    final repo = RepositoryPricingCatalog(client: client);
    for (final vendor in [false, true]) {
      await expectLater(
        repo.read(vendor: vendor),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST202'),
        ),
      );
    }
    expect(requests.map((r) => r.url.pathSegments.last), [
      'get_pricing_catalog',
      'get_pricing_catalog',
    ]);
  });

  test(
    'missing billing cycle defaults to monthly; explicit cycles are preserved',
    () {
      expect(BillingCycle.from(null), BillingCycle.month);
      expect(BillingCycle.from('month'), BillingCycle.month);
      expect(BillingCycle.from('quarter'), BillingCycle.quarter);
      expect(
        BillingCycle.month.endFrom(DateTime(2027, 1, 31, 12)),
        DateTime(2027, 2, 28, 12),
      );
      expect(
        BillingCycle.month.endFrom(DateTime(2028, 1, 31, 12)),
        DateTime(2028, 2, 29, 12),
      );
      expect(
        BillingCycle.quarter.endFrom(DateTime.utc(2026, 11, 30, 12)),
        DateTime.utc(2027, 2, 28, 12),
      );
      expect(() => BillingCycle.from('year'), throwsFormatException);
    },
  );
  test(
    'display cache expires; authority reads never reuse completed values',
    () async {
      final repo = RepositoryPricingCatalog(client: client, now: () => time);
      await repo.read(vendor: false, displayOnly: true);
      await repo.read(vendor: false, displayOnly: true);
      expect(requests, hasLength(1));
      await repo.read(vendor: false);
      expect(requests, hasLength(2));
      time = time.add(const Duration(seconds: 31));
      await repo.read(vendor: false, displayOnly: true);
      expect(requests, hasLength(3));
    },
  );
  test('combined RPC can seed the display-only pricing catalog', () async {
    final repo = RepositoryPricingCatalog(client: client, now: () => time);
    repo.seed(
      vendor: true,
      rows: [
        {'id': 'vendor-plan', 'billing_cycle': 'month'},
      ],
    );

    expect(repo.peekSnapshot(vendor: true)?.rows, hasLength(1));
    final rows = await repo.read(vendor: true, displayOnly: true);
    expect(rows.single['id'], 'vendor-plan');
    expect(requests, isEmpty);
    expect(
      () => (rows.single as Map)['id'] = 'changed',
      throwsUnsupportedError,
    );

    time = time.add(const Duration(minutes: 6));
    expect(repo.peekSnapshot(vendor: true), isNull);
    await repo.read(vendor: true, displayOnly: true);
    expect(requests, hasLength(1));
  });
  test('concurrent catalog reads share one query', () async {
    final repo = RepositoryPricingCatalog(client: client);
    gate = Completer<void>();
    final first = repo.read(vendor: true);
    final second = repo.read(vendor: true);
    await Future<void>.delayed(Duration.zero);
    gate!.complete();
    await Future.wait([first, second]);
    expect(requests, hasLength(1));
  });
  test(
    'personal force waits for the old read and shares one fresh read',
    () async {
      final repo = RepositoryPricingCatalog(client: client);
      final oldGate = gate = Completer<void>();
      final old = repo.read(vendor: false);
      final obsolete = expectLater(old, throwsStateError);
      await Future<void>.delayed(Duration.zero);

      final refresh = repo.read(vendor: false, force: true);
      expect(repo.read(vendor: false, force: true), same(refresh));
      expect(requests, hasLength(1));
      response = {
        'versions': [
          {'id': 'fresh'},
        ],
      };
      gate = null;
      oldGate.complete();
      await obsolete;
      expect((await refresh).single['id'], 'fresh');
      expect(requests, hasLength(2));
    },
  );
  test(
    'forced catalog read bypasses cache and invalidates an active read',
    () async {
      final repo = RepositoryPricingCatalog(client: client);
      await repo.read(vendor: true, displayOnly: true);
      expect(requests, hasLength(1));

      await repo.read(vendor: true, displayOnly: true, force: true);
      expect(requests, hasLength(2));
    },
  );
  test('saving invalidates completed display data', () async {
    final repo = RepositoryPricingCatalog(client: client);
    await repo.read(vendor: false, displayOnly: true);
    await repo.save(vendor: false, payload: {'billing_cycle': 'month'});
    await repo.read(vendor: false, displayOnly: true);
    expect(requests, hasLength(3));
  });
  test(
    'account change cannot reuse catalog or publish old pending data',
    () async {
      final repo = RepositoryPricingCatalog(client: client);
      gate = Completer<void>();
      final old = repo.read(vendor: false);
      final expectation = expectLater(old, throwsStateError);
      await signIn(client, id: 'other', email: 'two@example.com');
      gate!.complete();
      await expectation;
      gate = null;
      await repo.read(vendor: false, displayOnly: true);
      expect(requests, hasLength(2));
    },
  );
  test(
    'Excel query excludes images/games, preserves numeric JSON and no date limit',
    () async {
      response = [
        {
          'table_name': 'accounting_detail',
          'id': 'd',
          'value': 1234.5678,
          'date': '2028-01-01',
          'currency': 'TWD',
          'group': 'food',
        },
      ];
      final rows = await RepositoryPersonalExportRows(
        client: client,
      ).read('one@example.com');
      expect(rows.single['value'], 1234.5678);
      expect(rows.single['date'], '2028-01-01');
      final params = requests.first.url.queryParameters;
      expect(params['select'], 'table_name,record');
      expect(params['select'], isNot(contains('master_graph_url')));
      expect(params['select'], isNot(contains('sub_events')));
      expect(params['table_name'], isNot(contains('game_')));
      expect(params['table_name'], contains('point_record_detail'));
      expect(params['order'], contains('record->>id'));
      expect(params.keys, isNot(contains('date')));
    },
  );
  test('Excel pagination includes all dates and final page', () async {
    response = List.generate(
      1000,
      (i) => {'table_name': 'memory_trace', 'id': '$i'},
    );
    final rows = await RepositoryPersonalExportRows(
      client: client,
    ).read('one@example.com');
    expect(rows, hasLength(1001));
    expect(rows.last['start_date'], '2029-01-01');
    expect(requests, hasLength(3));
  });
  test('Excel rejects mismatched account before any query', () async {
    await expectLater(
      RepositoryPersonalExportRows(client: client).read('two@example.com'),
      throwsStateError,
    );
    expect(requests, isEmpty);
  });
  test(
    'feedback metadata excludes screenshots; explicit detail fetch reads them',
    () async {
      response = [];
      await ServiceFeedback().loadFeedbackPage(
        statuses: {'pending', 'in_progress'},
      );
      expect(
        requests.single.url.path,
        endsWith('/rpc/get_feedback_summary_page'),
      );
      final summaryRequest = jsonDecode(requests.single.body) as Map;
      expect(summaryRequest.keys, isNot(contains('screenshot')));
      expect(summaryRequest.keys, isNot(contains('cc')));
      response = {'content': 'Full feedback', 'screenshot_paths': <String>[]};
      final detail = await ServiceFeedback().loadDetail(3);
      expect(detail.content, 'Full feedback');
      expect(detail.screenshotPaths, isEmpty);
      expect(
        requests.last.url.queryParameters['select'],
        'content,screenshot_paths',
      );
      expect(requests.last.url.queryParameters['id'], 'eq.3');
    },
  );
}
