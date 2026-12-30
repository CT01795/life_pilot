import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ledger preview uses its own bounded RPC in both modes', () async {
    final kinds = <String>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        expect(request.url.path, endsWith('/get_my_dashboard_ledger_preview'));
        final params = jsonDecode(request.body) as Map<String, dynamic>;
        final kind = params['p_kind'] as String;
        kinds.add(kind);
        expect(
          params['p_account_id'],
          kind == 'points' ? 'points-id' : 'cash-id',
        );
        expect(
          DateTime.parse(
            params['p_day_end'] as String,
          ).isAfter(DateTime.parse(params['p_day_start'] as String)),
          isTrue,
        );
        return http.Response(
          jsonEncode([
            {'description': 'preview only', 'value': 8},
          ]),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    supabase = client;
    addTearDown(client.dispose);
    final repository = DashboardRepository();
    expect((await repository.loadAccountingPreview('cash-id')).single.value, 8);
    expect((await repository.loadPointsPreview('points-id')).single.value, 8);
    expect(kinds, ['accounting', 'points']);
  });

  test(
    'dashboard only confirms the row returned by the conditional update',
    () async {
      const email = 'person@example.com';
      final requests = <http.Request>[];
      final completion = <String, bool?>{'event': false, 'legacy': null};
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          final params = request.url.queryParameters;
          expect(params['account'], 'eq.$email');
          final id = params['id']!.substring(3);
          if (request.method == 'PATCH') {
            expect(params['is_completed'], 'not.is.true');
            expect(params['or'], isNull);
            expect(params['select'], 'id');
            final changed =
                completion.containsKey(id) && completion[id] != true;
            if (changed) completion[id] = true;
            return http.Response(
              jsonEncode(
                changed
                    ? [
                        {'id': id},
                      ]
                    : [],
              ),
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          expect(params['select'], 'is_completed');
          return http.Response(
            jsonEncode(
              completion.containsKey(id)
                  ? [
                      {'is_completed': completion[id]},
                    ]
                  : [],
            ),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'test-token',
          'token_type': 'bearer',
          'user': {
            'id': 'test-user',
            'email': email,
            'aud': 'authenticated',
            'app_metadata': {},
            'user_metadata': {},
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      supabase = client;
      addTearDown(client.dispose);
      final database = await newDatabaseFactoryMemory().openDatabase(
        'dashboard-completion.db',
      );
      addTearDown(database.close);
      final repository = DashboardRepository(
        localStore: LocalDataStore.withDatabase(database),
      );
      expect(
        await repository.completeEvent(id: 'event', account: email),
        CalendarCompletionStatus.completedNow,
      );
      expect(requests, hasLength(1));
      expect(
        await repository.completeEvent(id: 'event', account: email),
        CalendarCompletionStatus.alreadyCompleted,
      );
      expect(
        await repository.completeEvent(id: 'deleted', account: email),
        CalendarCompletionStatus.notFound,
      );
      expect(
        await repository.completeEvent(id: 'legacy', account: email),
        CalendarCompletionStatus.completedNow,
      );
      expect(requests, hasLength(6));
    },
  );

  test(
    'pull refresh reuses a current shared summary, never a late bootstrap',
    () async {
      const account = 'person@example.com';
      final bootstraps = <Completer<Object>>[];
      var requestArrived = Completer<void>();
      Future<void> waitForBootstrap(int count) async {
        while (bootstraps.length < count) {
          await requestArrived.future.timeout(const Duration(seconds: 4));
        }
      }

      var standaloneReads = 0;
      var previewReads = 0;
      int? previewError;
      Map<String, Object> event(String id) => {
        'id': id,
        'name': id,
        'start_date': DateTime.now().toUtc().toIso8601String(),
        'is_completed': false,
        'account': account,
        'is_shared': false,
      };
      Map<String, Object> snapshot(String id, int total) => {
        'setting': {
          'recommend_event_city': '台北',
          'recommend_place_city': '台中',
          'language': 'zh',
        },
        'today_events': [event(id)],
        'shared_ledgers': [
          {
            'share_id': 'share',
            'kind': 'accounting',
            'account_name': 'shared',
            'snapshot': {
              'totals': {'total': total},
              'entries': [],
            },
          },
        ],
      };
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          final Object body;
          if (request.url.path.endsWith(
            '/get_or_create_my_dashboard_core_v2',
          )) {
            expect(
              (jsonDecode(request.body) as Map)['p_include_shared_preview'],
              isFalse,
            );
            final pending = Completer<Object>();
            bootstraps.add(pending);
            requestArrived.complete();
            requestArrived = Completer<void>();
            body = await pending.future;
          } else if (request.url.path.endsWith(
            '/get_my_shared_ledger_home_preview',
          )) {
            previewReads++;
            if (previewError case final status?) {
              return http.Response(
                jsonEncode({
                  'message': 'Cannot read shared preview',
                  'code': status == 403 ? '42501' : 'XX000',
                }),
                status,
                headers: {'content-type': 'application/json'},
                request: request,
              );
            }
            body = {
              'totals': {'total': 3},
              'entries': [
                {
                  'entry': {'description': 'loaded after expansion'},
                },
              ],
            };
          } else {
            expect(request.url.path, endsWith('/calendar_events'));
            standaloneReads++;
            body = [event('direct')];
          }
          return http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      supabase = client;
      addTearDown(client.dispose);
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'dashboard-test-token',
          'token_type': 'bearer',
          'user': {
            'id': 'test-user',
            'email': account,
            'aud': 'authenticated',
            'app_metadata': {},
            'user_metadata': {},
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      final database = await newDatabaseFactoryMemory().openDatabase(
        'shared-home-lazy',
      );
      addTearDown(database.close);
      final locale = ProviderLocale(locale: const Locale('zh'));
      addTearDown(locale.dispose);
      final controller = ControllerDashboard(
        repository: DashboardRepository(
          localStore: LocalDataStore.withDatabase(database),
        ),
        localeProvider: locale,
      )..switchAccount(account);
      addTearDown(controller.dispose);
      final initial = controller.refreshCore(account: account);
      await waitForBootstrap(1);
      bootstraps.single.complete(snapshot('initial', 1));
      await initial;
      expect(controller.sharedToday(points: false)?['total'], 1);

      final older = controller.refreshCore(
        account: account,
        refreshShared: true,
      );
      final newest = controller.refreshCore(
        account: account,
        refreshShared: true,
      );
      await waitForBootstrap(3);
      bootstraps[2].complete(snapshot('newest', 3));
      await newest;
      bootstraps[1].complete(snapshot('obsolete', 2));
      await older;
      expect(controller.sharedToday(points: false)?['total'], 3);
      expect(controller.state.todayEvents.single.id, 'newest');
      expect(standaloneReads, 0);

      await controller.refreshTodaySchedule(account: account);
      expect(controller.state.todayEvents.single.id, 'direct');
      expect(standaloneReads, 1);
      expect(previewReads, 0);
      controller.setLedgerExpanded(points: false, expanded: true);
      final expanded = await controller.sharedSummary(points: false);
      expect(expanded?.entries, hasLength(1));
      expect(previewReads, 1);
      previewError = 500;
      await controller.refreshSharedSummary(points: false);
      expect(controller.sharedHomeCard(points: false).failed, isTrue);
      expect(controller.sharedHomeCard(points: false).entries, hasLength(1));
      expect(controller.sharedToday(points: false)?['total'], 3);
      expect(controller.state.todayEvents.single.id, 'direct');
      expect(standaloneReads, 1);
      previewError = 403;
      await controller.refreshSharedSummary(points: false);
      expect(controller.sharedHomeCard(points: false).entries, isNull);
      expect(controller.sharedToday(points: false), isNull);
      controller.switchAccount(null);
      expect(controller.sharedHomeCard(points: false).failed, isFalse);
    },
  );

  test('dashboard bootstrap returns setting and both summaries once', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'setting': {
              'recommend_event_city': '台北',
              'recommend_place_city': '台中',
              'language': 'zh',
              'accounting_account_id': 'accounting-id',
              'accounting_account_name': '現金',
              'point_account_id': 'point-id',
              'point_account_name': '積分',
            },
            'accounting': {
              'total': 120,
              'today_total': -10,
              'currency': 'TWD',
              'records': [],
            },
            'points': {'total': 50, 'today_total': 5, 'records': []},
            'shared_ledgers': [],
            'today_events': [
              {
                'id': 'today',
                'name': 'Today event',
                'start_date': DateTime.now().toUtc().toIso8601String(),
                'is_completed': false,
                'account': 'person@example.com',
                'is_shared': false,
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    supabase = client;

    final repository = DashboardRepository();
    final bootstrap = await repository.loadDashboardBootstrap(
      account: 'person@example.com',
    );

    expect(bootstrap.setting.accountingAccountName, '現金');
    expect(bootstrap.accounting?.total, 120);
    expect(bootstrap.points?.total, 50);
    expect(bootstrap.todayEvents?.single.id, 'today');
    expect(requests, hasLength(1));
    expect(
      requests.single.url.path,
      endsWith('/rpc/get_or_create_my_dashboard_core_v2'),
    );
  });

  test('dashboard ledger summaries each use one compact RPC', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final points = body['p_kind'] == 'points';
        return http.Response(
          jsonEncode({
            'total': points ? 1500 : 120.5,
            'today_total': points ? 20 : -30.5,
            if (!points) 'currency': 'TWD',
            'records': [
              {
                'description': 'recent',
                'value': points ? 20 : -30.5,
                if (points) 'type': '+',
                if (!points) 'currency': 'TWD',
                'date': '2026-11-11T03:00:00Z',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    supabase = client;

    final repository = DashboardRepository();
    final accounting = await repository.loadAccountingSummary(accountId: 'a');
    final points = await repository.loadPointSummary(accountId: 'p');

    expect(accounting.total, 120.5);
    expect(accounting.todayTotal, -30.5);
    expect(points.total, 1500);
    expect(points.todayTotal, 20);
    expect(requests, hasLength(2));
    expect(
      requests.every(
        (r) => (jsonDecode(r.body) as Map)['p_include_preview'] == false,
      ),
      isTrue,
    );
    expect(
      requests.every(
        (request) =>
            request.url.path.endsWith('/rpc/get_my_dashboard_ledger_summary'),
      ),
      isTrue,
    );
  });

  test(
    'schedule list omits deferred detail and one detail read restores it',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'test-key',
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.url.queryParameters['select']?.contains('description') ==
              true) {
            return http.Response(
              jsonEncode({
                'id': 'event',
                'name': 'Event',
                'description': 'Full detail',
                'sub_events': [
                  {'id': 'child'},
                ],
                'account': 'person@example.com',
              }),
              200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      supabase = client;
      final repository = DashboardRepository();

      await repository.loadTodayEvents('person@example.com');
      final summarySelect = requests.single.url.queryParameters['select']!;
      expect(summarySelect, isNot(contains('description')));
      expect(summarySelect, isNot(contains('sub_events')));

      final detail = await repository.loadCalendarEventDetail(
        summary: CalendarEvent(id: 'event', name: 'Event'),
        account: 'person@example.com',
      );
      expect(detail.description, 'Full detail');
      expect(detail.subEvents.single['id'], 'child');
      expect(requests, hasLength(2));
    },
  );

  test('each home recommendation section requests only its own city', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'events': [
              {'id': 'event', 'name': 'Event'},
            ],
            'places': [
              {'id': 'place', 'name': 'Place'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    supabase = client;

    final repository = DashboardRepository();
    expect((await repository.loadRecommendEvents('台北')).single.id, 'event');
    expect(requests, hasLength(1));
    expect(
      requests.single.url.path,
      endsWith('/rpc/get_home_recommendation_cards'),
    );
    expect(jsonDecode(requests.single.body), {
      'p_event_city': '台北',
      'p_place_city': null,
      'p_limit': 5,
    });
    expect((await repository.loadRecommendPlaces('台中')).single.id, 'place');
    expect(requests, hasLength(2));
    expect(
      requests.last.url.path,
      endsWith('/rpc/get_home_recommendation_cards'),
    );
    expect(jsonDecode(requests.last.body), {
      'p_event_city': null,
      'p_place_city': '台中',
      'p_limit': 5,
    });
  });
}
