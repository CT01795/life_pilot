import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/auth/repository_account_deletion.dart';
import 'package:life_pilot/feedback/service_feedback.dart';
import 'package:life_pilot/local_storage/service_local_data_transfer.dart';
import 'package:life_pilot/utils/repository_session_reads.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/utils/supabase.dart';

Future<void> login(SupabaseClient client, String id) =>
    client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'token-$id',
        'token_type': 'bearer',
        'user': {
          'id': id,
          'email': '$id@example.com',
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
  Completer<void>? gate;
  Object? payload;
  var status = 200;
  setUp(() async {
    requests = [];
    gate = null;
    payload = [];
    status = 200;
    client = SupabaseClient(
      'https://example.supabase.co',
      'public-key',
      httpClient: MockClient((request) async {
        requests.add(request);
        final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
        final isExport =
            request.url.path.endsWith('export_my_personal_excel_rows') ||
            request.url.path.endsWith('export_my_cloud_data_for_local');
        final pending = gate, code = status;
        var body = isExport && offset > 0 ? [] : payload;
        if (request.url.path.endsWith('export_my_personal_excel_rows') &&
            code == 200) {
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
        if (pending != null) await pending.future;
        return http.Response(
          jsonEncode(body),
          code,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    supabase = client;
    await login(client, 'one');
  });
  tearDown(() => client.dispose());

  test(
    'one verified module round serves sequential menu and offline reads',
    () async {
      payload = [
        {'module_key': 'game', 'stop_at': null},
        {'module_key': 'stock', 'stop_at': null},
      ];
      final verification = ModuleGrantVerification(
        'one@example.com',
        () => true,
      );
      final service = ServiceModule();
      expect(await service.loadVerifiedMenu('one@example.com', verification), [
        'game',
        'stock',
      ]);
      expect(
        await service.loadOfflineGrants(
          'one@example.com',
          verification: verification,
        ),
        {'game': null},
      );
      expect(requests, hasLength(1));
      verification.invalidate();
      expect(
        await service.loadModulesFromServer('one@example.com', force: true),
        ['game', 'stock'],
      );
      expect(requests, hasLength(2));
    },
  );

  final operations = <String, Future<Object?> Function()>{
    'module admin': () =>
        ServiceModule().loadUserModulesAsAdmin('one@example.com'),
    'module own': () =>
        ServiceModule().loadModulesFromServer('one@example.com'),
    'feedback list': () => ServiceFeedback().loadFeedbackPage(
      statuses: {'pending', 'in_progress'},
    ),
    'Excel pages': () => RepositoryPersonalExportRows().read('one@example.com'),
    'deletion own': () => RepositoryAccountDeletion().ownRequest(),
    'retention preview': () =>
        ServiceLocalDataTransfer().cloudAnswerRetention(),
  };
  for (final operation in operations.entries) {
    test(
      '${operation.key}: simultaneous reads share, later read stays fresh',
      () async {
        if (operation.key == 'retention preview') payload = {'days': 0};
        gate = Completer<void>();
        final a = operation.value(), b = operation.value();
        await Future<void>.delayed(Duration.zero);
        expect(requests, hasLength(1));
        gate!.complete();
        await Future.wait([a, b]);
        gate = null;
        await operation.value();
        expect(requests, hasLength(2));
      },
    );
  }
  test(
    'explicit feedback refresh does not rejoin the timed-out original',
    () async {
      final service = ServiceFeedback();
      final oldGate = gate = Completer<void>();
      final old = service.loadFeedbackPage(statuses: {'pending'});
      await Future<void>.delayed(Duration.zero);
      await expectLater(
        old.timeout(Duration.zero),
        throwsA(isA<TimeoutException>()),
      );
      gate = null;
      await service.loadFeedbackPage(statuses: {'pending'}, fresh: true);
      expect(requests, hasLength(2));
      oldGate.complete();
      await old;
    },
  );

  test('different module targets do not share a response', () async {
    gate = Completer<void>();
    final a = ServiceModule().loadUserModulesAsAdmin('one@example.com');
    final b = ServiceModule().loadUserModulesAsAdmin('two@example.com');
    await Future<void>.delayed(Duration.zero);
    expect(requests, hasLength(2));
    gate!.complete();
    await Future.wait([a, b]);
  });
  test(
    'module writes invalidate active reads; old completion cannot replace new data',
    () async {
      payload = [
        {'module_key': 'points'},
      ];
      gate = Completer<void>();
      final oldGate = gate!;
      final old = ServiceModule().loadUserModulesAsAdmin('one@example.com');
      final checked = expectLater(old, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      gate = null;
      await ServiceModule().saveUserModulesAsAdmin(
        account: 'one@example.com',
        moduleKeys: ['game'],
      );
      payload = [
        {'module_key': 'game'},
      ];
      expect(await ServiceModule().loadUserModulesAsAdmin('one@example.com'), [
        'game',
      ]);
      oldGate.complete();
      await checked;
      expect(requests, hasLength(3));
    },
  );
  test(
    'deletion writes invalidate both list kinds without automatic retry',
    () async {
      gate = Completer<void>();
      final oldGate = gate!;
      final old = RepositoryAccountDeletion().ownRequest();
      final checked = expectLater(old, throwsStateError);
      await Future<void>.delayed(Duration.zero);
      gate = null;
      await RepositoryAccountDeletion().cancel();
      payload = [
        {'id': 'r', 'status': 'cancel_pending'},
      ];
      expect(
        (await RepositoryAccountDeletion().ownRequest())?['status'],
        'cancel_pending',
      );
      oldGate.complete();
      await checked;
      expect(
        requests.where(
          (r) => r.url.path.endsWith('cancel_account_deletion_request'),
        ),
        hasLength(1),
      );
    },
  );
  test(
    'feedback update prevents pending metadata from becoming current',
    () async {
      final reads = RepositorySessionReads(client);
      final pending = Completer<int>();
      final old = reads.read('feedback', 'example', () => pending.future);
      final checked = expectLater(old, throwsStateError);
      await ServiceFeedback().sendFeedback(
        account: 'one@example.com',
        subject: 'test',
        content: 'test',
      );
      pending.complete(1);
      await checked;
    },
  );
  test(
    'session switch rejects old private results and makes a separate read',
    () async {
      final repo = RepositorySessionReads(client);
      final pending = Completer<int>();
      final old = repo.read('private', 'same', () => pending.future);
      final checked = expectLater(old, throwsStateError);
      await login(client, 'two');
      expect(await repo.read('private', 'same', () async => 2), 2);
      pending.complete(1);
      await checked;
    },
  );
  test(
    'failed reads release their slot and retry instead of caching errors',
    () async {
      payload = {'code': '42501', 'message': 'denied'};
      status = 403;
      await expectLater(
        RepositoryAccountDeletion().ownRequest(),
        throwsA(isA<PostgrestException>()),
      );
      payload = [];
      status = 200;
      expect(await RepositoryAccountDeletion().ownRequest(), isNull);
      expect(requests, hasLength(2));
    },
  );
  testWidgets('timeout permits retry and observes a late underlying error', (
    tester,
  ) async {
    final reads = RepositorySessionReads(client), pending = Completer<int>();
    final old = reads.read(
      'slow',
      'key',
      () => pending.future,
      timeout: const Duration(seconds: 1),
    );
    final checked = expectLater(old, throwsA(isA<TimeoutException>()));
    await tester.pump(const Duration(seconds: 2));
    await checked;
    expect(await reads.read('slow', 'key', () async => 2), 2);
    pending.completeError(StateError('late'));
    await tester.pump();
  });
  test('signed-out requests never reach the database', () async {
    await client.auth.signOut(scope: SignOutScope.local);
    requests.clear();
    await expectLater(
      ServiceModule().loadUserModulesAsAdmin('one@example.com'),
      throwsStateError,
    );
    expect(requests, isEmpty);
  });
  test('shared export rows cannot be mutated by a consumer', () async {
    payload = [
      {'table_name': 'memory_trace', 'id': 'm', 'value': 23.4},
    ];
    final rows = await RepositoryPersonalExportRows().read('one@example.com');
    expect(() => rows.clear(), throwsUnsupportedError);
    expect(() => rows.single['value'] = 0, throwsUnsupportedError);
  });
}
