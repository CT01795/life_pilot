import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'foreground counts request only visible accounts and reject absent rows',
    () async {
      final requests = <http.Request>[];
      var missing = false;
      final client = SupabaseClient(
        'https://example.supabase.co',
        'key',
        httpClient: MockClient((request) async {
          requests.add(request);
          final ids = (jsonDecode(request.body)['p_account_ids'] as List)
              .cast<String>();
          return http.Response(
            jsonEncode([
              if (!missing)
                for (final id in ids)
                  {'account_id': id, 'pending_count': id == 'a' ? 0 : 2},
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'token-test',
          'token_type': 'bearer',
          'user': {
            'id': 'test',
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      final first = ServiceLedgerSharing(client: client);
      final second = ServiceLedgerSharing(client: client);
      expect(
        await Future.wait([
          first.pendingCountOnResume(LedgerKind.accounting, 'b'),
          second.pendingCountOnResume(LedgerKind.accounting, 'a'),
          first.pendingCountOnResume(LedgerKind.accounting, 'b'),
        ]),
        [2, 0, 2],
      );
      expect(
        requests.single.url.pathSegments.last,
        'get_my_visible_ledger_pending_counts',
      );
      expect(jsonDecode(requests.single.body), {
        'p_kind': 'accounting',
        'p_account_ids': ['a', 'b'],
      });
      missing = true;
      await expectLater(
        first.pendingCountOnResume(LedgerKind.points, 'x'),
        throwsFormatException,
      );
    },
  );

  test('manual detail refresh starts a new combined read', () async {
    final reads = <Completer<http.Response>>[];
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((request) {
        expect(
          request.url.pathSegments.last,
          'get_my_shared_ledger_detail_first_page',
        );
        final response = Completer<http.Response>();
        requests.add(request);
        reads.add(response);
        return response.future;
      }),
    );
    addTearDown(client.dispose);
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token-test',
        'token_type': 'bearer',
        'user': {
          'id': 'test',
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    final sharing = ServiceLedgerSharing(client: client);
    Future<List<Object>> result(SharedLedgerDetailReads read) =>
        Future.wait<Object>([read.canPropose, read.totals, read.entries]);
    final old = result(sharing.detailFirstPage('a'));
    final oldJoined = result(sharing.detailFirstPage('a'));
    final fresh = result(sharing.detailFirstPage('a', fresh: true));
    final freshJoined = result(sharing.detailFirstPage('a'));
    await Future<void>.delayed(Duration.zero);
    expect(reads, hasLength(2));
    http.Response response(
      int total,
      bool allowed,
      http.Request request,
    ) => http.Response(
      '{"can_propose":$allowed,"totals":{"total":$total},"entries":[{"id":"$total"}]}',
      200,
      headers: {'content-type': 'application/json'},
      request: request,
    );
    reads.last.complete(response(12, false, requests.last));
    expect(await fresh, [
      false,
      {'total': 12},
      [
        {'id': '12'},
      ],
    ]);
    expect(await freshJoined, await fresh);
    reads.first.complete(response(1, true, requests.first));
    expect(await oldJoined, await old);
    expect((await old)[0], isTrue);
  });
  test(
    'foreground proposal counts share a fresh read, not the old one',
    () async {
      final reads = <Completer<http.Response>>[];
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'key',
        httpClient: MockClient((request) {
          requests.add(request);
          final response = Completer<http.Response>();
          reads.add(response);
          return response.future;
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'token-test',
          'token_type': 'bearer',
          'user': {
            'id': 'test',
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      final sharing = ServiceLedgerSharing(client: client);
      final old = sharing.pendingCountOnResume(LedgerKind.accounting, 'a');
      await Future<void>.delayed(Duration.zero);
      final fresh = sharing.pendingCountOnResume(LedgerKind.accounting, 'a');
      final joined = sharing.pendingCountOnResume(LedgerKind.accounting, 'a');
      await Future<void>.delayed(Duration.zero);
      expect(reads, hasLength(2));
      http.Response result(int count, http.Request request) => http.Response(
        '[{"account_id":"a","pending_count":$count}]',
        200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
      reads.last.complete(result(2, requests.last));
      expect(await fresh, 2);
      expect(await joined, 2);
      reads.first.complete(result(1, requests.first));
      expect(await old, 1);
    },
  );
  test(
    'missing overview and proposal RPCs fail without cross-query fallback',
    () async {
      final calls = <String>[];
      final client = SupabaseClient(
        'https://example.supabase.co',
        'key',
        httpClient: MockClient((request) async {
          calls.add(request.url.pathSegments.last);
          return http.Response(
            '{"code":"PGRST202","message":"missing"}',
            404,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'token-test',
          'token_type': 'bearer',
          'user': {
            'id': 'test',
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      final sharing = ServiceLedgerSharing(client: client);
      final missing = throwsA(
        isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST202'),
      );
      await expectLater(
        sharing.pendingCount(LedgerKind.accounting, 'a'),
        missing,
      );
      await expectLater(
        sharing.pendingCountOnResume(LedgerKind.points, 'a'),
        missing,
      );
      await expectLater(
        sharing.overviewPage(
          LedgerKind.accounting,
          0,
          limit: 11,
          visibleLimit: 10,
        ),
        missing,
      );
      expect(calls, [
        'get_my_ledger_account_pending_count',
        'get_my_visible_ledger_pending_counts',
        'list_my_shared_ledger_overview_window',
      ]);
    },
  );
  test('dashboard uses only the combined preview endpoint', () async {
    final requests = <http.Request>[];
    var missing = false;
    final client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          missing
              ? '{"code":"PGRST202","message":"missing"}'
              : request.url.path.endsWith('_by_kind')
              ? '[]'
              : '{"totals":{"total":-50},"entries":[{"entry":{"description":"Lunch","value":-50,"currency":"TWD"}}]}',
          missing ? 404 : 200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token-test',
        'token_type': 'bearer',
        'user': {
          'id': 'test',
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    final sharing = ServiceLedgerSharing(client: client);
    final snapshot = await sharing.homePreview('a');
    expect(snapshot.totals['total'], -50);
    expect(snapshot.entries.single['entry'], containsPair('value', -50));
    missing = true;
    await expectLater(
      sharing.homePreview('a'),
      throwsA(
        isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST202'),
      ),
    );
    expect(requests.map((r) => r.url.pathSegments.last), [
      'get_my_shared_ledger_home_preview',
      'get_my_shared_ledger_home_preview',
    ]);
    requests.clear();
    missing = false;
    for (final kind in LedgerKind.values) {
      await sharing.receivedKindPage(kind, 0);
      await sharing.receivedKindPage(kind, 10);
    }
    expect(requests.map((r) => jsonDecode(r.body)['p_kind']), [
      'accounting',
      'accounting',
      'points',
      'points',
    ]);
    expect(requests.map((r) => jsonDecode(r.body)['p_offset']), [0, 10, 0, 10]);
    requests.clear();
    missing = true;
    final notDeployed = throwsA(
      isA<PostgrestException>().having((e) => e.code, 'code', 'PGRST202'),
    );
    await expectLater(
      sharing.receivedKindPage(LedgerKind.accounting, 0),
      notDeployed,
    );
    final detail = sharing.detailFirstPage('a');
    await expectLater(
      Future.wait<Object>([detail.canPropose, detail.totals, detail.entries]),
      notDeployed,
    );
    expect(requests.map((r) => r.url.pathSegments.last), [
      'list_my_shared_ledgers_by_kind',
      'get_my_shared_ledger_detail_first_page',
    ]);
  });
  test('shared image permission uses dedicated RPCs', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((request) async {
        requests.add(request);
        return http.Response(
          '',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token-test',
        'token_type': 'bearer',
        'user': {
          'id': 'test',
          'aud': 'authenticated',
          'created_at': '2026-01-01T00:00:00Z',
        },
      }),
    );
    final sharing = ServiceLedgerSharing(client: client);
    await sharing.allowImageChanges('share-a', true);
    await sharing.allowImageChanges('share-a', false);
    expect(requests.map((r) => r.url.pathSegments.last), [
      'set_my_ledger_share_image_permission',
      'set_my_ledger_share_image_permission',
    ]);
    expect(requests.map((r) => jsonDecode(r.body)['p_allowed']), [true, false]);
  });
  for (final legacy in [false, true]) {
    test(
      'batches simultaneous reads without fallback (missing: $legacy)',
      () async {
        final requests = <String>[];
        final client = SupabaseClient(
          'https://example.supabase.co',
          'key',
          httpClient: MockClient((request) async {
            final rpc = request.url.pathSegments.last;
            requests.add(rpc);
            final body = jsonDecode(request.body) as Map;
            final batch = rpc.endsWith('_batch');
            final missing = batch && legacy;
            final Object response = missing
                ? {'code': 'PGRST202', 'message': 'missing'}
                : batch
                ? {
                    for (final id in body['p_share_ids'] as List)
                      id: {'total': id == 'a' ? 10 : 20},
                  }
                : {'total': body['p_share_id'] == 'a' ? 10 : 20};
            return http.Response(
              jsonEncode(response),
              missing ? 404 : 200,
              headers: {'content-type': 'application/json'},
              request: request,
            );
          }),
        );
        addTearDown(client.dispose);
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': 'token-test',
            'token_type': 'bearer',
            'user': {
              'id': 'test',
              'aud': 'authenticated',
              'created_at': '2026-01-01T00:00:00Z',
            },
          }),
        );
        final now = DateTime(2026, 11, 3);
        final sharing = ServiceLedgerSharing(client: client);
        Future<List<Map<String, dynamic>>> batch() => Future.wait([
          sharing.totals('a', now: now),
          sharing.totals('b', now: now),
        ]);
        if (legacy) {
          await expectLater(
            batch(),
            throwsA(
              isA<PostgrestException>().having(
                (e) => e.code,
                'code',
                'PGRST202',
              ),
            ),
          );
        } else {
          expect((await batch()).map((r) => r['total']), [10, 20]);
        }
        expect(requests, ['get_my_shared_ledger_totals_batch']);
        requests.clear();
        expect((await sharing.totals('a', now: now))['total'], 10);
        expect(requests, ['get_my_shared_ledger_totals']);
      },
    );
  }
}
