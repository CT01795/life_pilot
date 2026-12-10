import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _user = {
  'id': 'refresh-owner',
  'email': 'refresh@example.com',
  'aud': 'authenticated',
  'created_at': '2026-01-01T00:00:00Z',
};

Map<String, Object?> _usage(int used) => {
  'quota_free_periods': [],
  'usage': [
    {'resource': 'calendar_events', 'used': used, 'quota': 30},
    {'resource': 'accounting_detail', 'used': 2, 'quota': 80},
  ],
  'status': {'plan': 'free', 'status': 'active'},
  'entitlements': [],
  'cumulative_quotas': {'recommended_events': 5, 'recommended_attractions': 2},
  'cloud_recommendation_quotas': {
    'recommended_events': 5,
    'recommended_attractions': 2,
  },
  'recommendation_counts': [0, 0],
};

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ControllerAuth auth;
  late LocalDataStore store;
  late SupabaseClient client;
  late List<Completer<bool>> checks;
  late List<Completer<({int status, Object body})>> usages;
  late List<Completer<int>> focusedUsages;
  var databaseId = 0;

  setUp(() async {
    checks = [];
    usages = [];
    focusedUsages = [];
    client = SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient((request) async {
        final endpoint = request.url.pathSegments.last;
        var status = 200;
        Object body;
        switch (endpoint) {
          case 'user':
            body = client.auth.currentUser!.toJson();
          case 'is_my_life_pilot_account_disabled':
            final gate = Completer<bool>();
            checks.add(gate);
            body = await gate.future;
          case 'get_my_subscription_bootstrap_v2':
            final gate = Completer<({int status, Object body})>();
            usages.add(gate);
            final response = await gate.future;
            status = response.status;
            body = response.body;
          case 'get_my_mutated_resource_usage':
            expect(jsonDecode(request.body), {
              'p_resource': 'accounting_detail',
            });
            final gate = Completer<int>();
            focusedUsages.add(gate);
            body = await gate.future;
          default:
            throw StateError('Unexpected request: ${request.url.path}');
        }
        return http.Response(
          jsonEncode(body),
          status,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    supabase = client;
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token',
        'token_type': 'bearer',
        'user': _user,
      }),
    );
    final databasePath = 'auth-refresh-${databaseId++}';
    final db = await databaseFactoryMemory.openDatabase(databasePath);
    store = LocalDataStore.withDatabase(db);
    auth = ControllerAuth(localStore: store);
    addTearDown(() async {
      auth.dispose();
      await client.dispose();
      await db.close();
      await databaseFactoryMemory.deleteDatabase(databasePath);
    });
  });

  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 100 && !done(); i++) {
      await _flush();
    }
    expect(done(), isTrue);
  }

  for (final existingCloud in [false, true]) {
    test(
      'local metadata persists only when no choice exists (saved=$existingCloud)',
      () async {
        final email = _user['email']!;
        if (existingCloud) {
          await store.setPreferredLocation(email, DataStorageLocation.cloud);
        }
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': 'local-default',
            'token_type': 'bearer',
            'user': {
              ..._user,
              'app_metadata': {'default_storage': 'local'},
            },
          }),
        );
        final startup = auth.checkLoginStatus();
        await until(() => checks.isNotEmpty);
        final expected = existingCloud
            ? DataStorageLocation.cloud
            : DataStorageLocation.local;
        expect(auth.preferredStorage, expected);
        expect(await store.preferredLocation(email), expected);
        checks.single.complete(false);
        await startup;
        await until(() => usages.isNotEmpty);
        usages.single.complete((status: 200, body: _usage(1)));
        await _flush();
      },
    );
  }

  for (final existingLocal in [false, true]) {
    test(
      'new cloud default respects saved storage and shows guide once ($existingLocal)',
      () async {
        final email = _user['email']!;
        if (existingLocal) {
          await store.setPreferredLocation(email, DataStorageLocation.local);
        }
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': 'cloud-default',
            'token_type': 'bearer',
            'user': {
              ..._user,
              'app_metadata': {
                'default_storage': 'cloud',
                'storage_setup_guide': 1,
              },
            },
          }),
        );
        final startup = auth.checkLoginStatus();
        await until(() => checks.isNotEmpty);
        expect(await auth.shouldShowStorageSetupGuide(), isFalse);
        checks.single.complete(false);
        await startup;
        await until(() => usages.isNotEmpty);
        usages.single.complete((status: 200, body: _usage(1)));
        await until(() => auth.storageSetupGuideEligible);
        final location = existingLocal
            ? DataStorageLocation.local
            : DataStorageLocation.cloud;
        expect(auth.preferredStorage, location);
        expect(await store.preferredLocation(email), location);
        expect(await auth.shouldShowStorageSetupGuide(), isTrue);
        await auth.dismissStorageSetupGuide();
        expect(await auth.shouldShowStorageSetupGuide(), isFalse);
        expect(
          await store.hasSeenStorageSetupGuide('someone-else@example.com'),
          isFalse,
        );
      },
    );
  }

  test(
    'a pending storage switch cannot override a newly signed-in account',
    () async {
      final startup = auth.checkLoginStatus();
      await until(() => checks.length == 1);
      checks.first.complete(false);
      await startup;
      await until(() => usages.length == 1);
      usages.first.complete((status: 200, body: _usage(1)));
      await _flush();
      final switching = auth.setPreferredStorage(DataStorageLocation.local);
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'other-token',
          'token_type': 'bearer',
          'user': {..._user, 'id': 'other', 'email': 'other@example.com'},
        }),
      );
      final newLogin = auth.checkLoginStatus();
      await until(() => checks.length == 2);
      checks.last.complete(false);
      await newLogin;
      await switching;
      expect(auth.currentAccount, 'other@example.com');
      expect(auth.preferredStorage, DataStorageLocation.cloud);
      expect(await store.preferredLocation('other@example.com'), isNull);
      await until(() => usages.length == 2);
      usages.last.complete((status: 200, body: _usage(2)));
      await _flush();
    },
  );

  test(
    'queued verification blocks startup until the follow-up succeeds',
    () async {
      final startup = auth.checkLoginStatus();
      await until(() => checks.length == 1);
      final forced = auth.validateCurrentAccount(force: true);
      expect(auth.validateCurrentAccount(force: true), same(forced));
      expect(checks, hasLength(1));
      checks.first.complete(false);
      await until(() => checks.length == 2);
      expect(auth.accountVerificationBlocked, isTrue);
      expect(usages, isEmpty);
      checks.last.complete(false);
      expect(await forced, AccountValidationResult.valid);
      await startup;
      await until(() => usages.isNotEmpty);
      usages.single.complete((status: 200, body: _usage(1)));
      await until(() => auth.subscription['calendar_events']?.used == 1);
      expect(auth.accountVerificationBlocked, isFalse);
    },
  );

  test(
    'focused usage preserves quota and ignores an older same-resource reply',
    () async {
      final startup = auth.checkLoginStatus();
      await until(() => checks.isNotEmpty);
      checks.single.complete(false);
      await startup;
      await until(() => usages.isNotEmpty);
      usages.single.complete((status: 200, body: _usage(1)));
      await until(() => auth.subscription['accounting_detail']?.quota == 80);
      final old = auth.refreshSubscriptionResource('accounting_detail');
      await until(() => focusedUsages.length == 1);
      final next = auth.refreshSubscriptionResource('accounting_detail');
      await until(() => focusedUsages.length == 2);
      focusedUsages.last.complete(6);
      await next;
      focusedUsages.first.complete(3);
      await old;
      expect(auth.subscription['accounting_detail']?.used, 6);
      expect(auth.subscription['accounting_detail']?.quota, 80);
      expect(auth.subscription['calendar_events']?.used, 1);
      expect(usages, hasLength(1));
    },
  );

  for (final oldFails in [false, true]) {
    test(
      'late subscription response cannot replace fresher data (failure=$oldFails)',
      () async {
        final startup = auth.checkLoginStatus();
        await until(() => checks.isNotEmpty);
        checks.single.complete(false);
        await startup;
        await until(() => usages.isNotEmpty);
        final refresh = auth.refreshSubscriptionUsage();
        await until(() => usages.length == 2);
        usages.last.complete((status: 200, body: _usage(8)));
        await refresh;
        usages.first.complete(
          oldFails
              ? (status: 400, body: {'message': 'old request failed'})
              : (status: 200, body: _usage(2)),
        );
        await _flush();
        expect(auth.subscription['calendar_events']?.used, 8);
      },
    );
  }
}
