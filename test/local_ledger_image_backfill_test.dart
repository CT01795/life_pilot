import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:life_pilot/accounting/model_account_thumbnail.dart';
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Store extends LocalDataStore {
  _Store(super.database) : super.withDatabase();

  final queued = Completer<void>();
  final release = Completer<void>();
  final finished = Completer<void>();

  @override
  Future<void> backfillLocalLedgerThumbnail({
    required String owner,
    OfflineProfile? profile,
    required String resource,
    required String id,
    required String expectedImage,
    required Object? expectedThumbnail,
    required String thumbnail,
    required void Function() assertCurrent,
  }) async {
    queued.complete();
    await release.future;
    try {
      await super.backfillLocalLedgerThumbnail(
        owner: owner,
        profile: profile,
        resource: resource,
        id: id,
        expectedImage: expectedImage,
        expectedThumbnail: expectedThumbnail,
        thumbnail: thumbnail,
        assertCurrent: assertCurrent,
      );
    } finally {
      finished.complete();
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final scenario in [
    'normal',
    'scope changed',
    'photo replaced',
    'storage moved',
  ]) {
    test('signed-in device backfill: $scenario', () async {
      final db = await databaseFactoryMemory.openDatabase(
        'ledger-thumb-$scenario',
      );
      addTearDown(db.close);
      final store = _Store(db);
      const owner = 'owner@example.com';
      const table = 'accounting_account';
      const account = 'account';
      final client = SupabaseClient(
        'https://example.supabase.co',
        'key',
        httpClient: MockClient((_) async => fail('Must not read from cloud')),
      );
      addTearDown(client.dispose);
      supabase = client;
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'test-token',
          'token_type': 'bearer',
          'user': {
            'id': 'owner',
            'email': owner,
            'aud': 'authenticated',
            'created_at': '2026-01-01T00:00:00Z',
          },
        }),
      );
      await store.setPreferredLocation(owner, DataStorageLocation.local);
      final bytes = img.encodePng(img.Image(width: 480, height: 360));
      final original = base64Encode(bytes);
      Future<void> put(String image, [String? cover]) => store.put(
        owner: owner,
        resource: table,
        id: account,
        data: {
          'id': account,
          'account': 'Wallet',
          'is_valid': true,
          'master_graph_url': image,
          'thumbnail_base64': cover,
        },
      );
      await put(original);
      var active = true;
      final images = RepositoryAccountImage(localStore: store);
      Future<List<int>?> read({required bool thumbnail}) => images.read(
        table: table,
        accountId: account,
        owner: owner,
        storage: DataStorageLocation.local,
        thumbnail: thumbnail,
        isCurrent: () => active,
      );
      expect(await read(thumbnail: true), isNull);
      expect(store.queued.isCompleted, isFalse);
      expect(await read(thumbnail: false), orderedEquals(bytes));
      await store.queued.future.timeout(const Duration(seconds: 10));
      if (scenario == 'scope changed') active = false;
      if (scenario == 'photo replaced') await put('new original', 'new cover');
      if (scenario == 'storage moved') {
        await store.setPreferredLocation(owner, DataStorageLocation.cloud);
      }
      store.release.complete();
      await store.finished.future.timeout(const Duration(seconds: 10));
      final row = (await store.readOnlyRow(
        owner: owner,
        resource: table,
        id: account,
      ))!;
      expect(
        row['master_graph_url'],
        scenario == 'photo replaced' ? 'new original' : original,
      );
      final cover = row['thumbnail_base64'] as String?;
      if (scenario == 'normal') {
        expect(ModelAccountThumbnail.longestEdge(cover), 320);
      } else {
        expect(cover, scenario == 'photo replaced' ? 'new cover' : isNull);
      }
    });
  }
}
