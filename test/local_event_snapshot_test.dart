import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  late Database database;
  late LocalDataStore store;
  var sequence = 0;
  const owner = 'one@example.com', resource = 'memory_trace';
  Future<void> put(
    String id, {
    String account = owner,
    String table = resource,
  }) => store.put(
    owner: account,
    resource: table,
    id: id,
    data: {'id': id, 'name': id, 'start_date': '2026-10-01'},
  );
  Future<List<Map<String, dynamic>>> read() =>
      store.readOnlyRows(owner: owner, resource: resource);

  setUp(() async {
    database = await databaseFactoryMemory.openDatabase(
      'snapshot-${sequence++}',
    );
    store = LocalDataStore.withDatabase(database);
  });
  tearDown(() => database.close());

  test(
    'memory thumbnail backfill cannot overwrite a changed original',
    () async {
      await store.put(
        owner: owner,
        resource: resource,
        id: 'photo',
        data: {'id': 'photo', 'name': 'Trip', 'master_graph_url': 'original'},
      );
      await store.backfillMemoryThumbnail(
        owner: owner,
        id: 'photo',
        expectedImage: 'old',
        thumbnail: 'stale',
      );
      expect((await read()).single['thumbnail_base64'], isNull);
      await store.backfillMemoryThumbnail(
        owner: owner,
        id: 'photo',
        expectedImage: 'original',
        thumbnail: 'preview',
      );
      expect((await read()).single['master_graph_url'], 'original');
      expect((await read()).single['thumbnail_base64'], 'preview');
    },
  );

  test('memory pages keep gap, undated rows and account isolation', () async {
    for (final (id, date, account) in [
      ('today', '2026-11-27', owner),
      ('undated', null, owner),
      ('malformed', 'not a date', owner),
      ('old', '2026-07-05', owner),
      ('older', '2026-07-04', owner),
      ('other', '2026-11-27', 'other@example.com'),
    ]) {
      await store.put(
        owner: account,
        resource: resource,
        id: id,
        data: {'id': id, 'name': id, 'start_date': date},
      );
    }
    final lookup = ModelOfflineMemorySearch(
      keywords: '',
      labels: (free: '', pay: '', indoor: '', outdoor: ''),
    );
    Future<OfflineMemoryPage> page(int offset) => store.readMemoryBrowserPage(
      owner: owner,
      search: lookup,
      offset: offset,
      limit: 2,
      city: null,
      includeCounts: offset == 0,
    );
    final first = await page(0);
    expect(first.total, 5);
    expect(
      [
        ...first.rows,
        ...(await page(2)).rows,
        ...(await page(4)).rows,
      ].map((row) => row['id']),
      unorderedEquals(['today', 'undated', 'malformed', 'old', 'older']),
    );
  });

  test('memory multi-city selection filters before pagination', () async {
    for (final (id, city, date) in [
      ('one', '臺北市', '2026-12-08'),
      ('two', '新北市', '2026-12-07'),
      ('outside', '台中市', '2026-12-09'),
    ]) {
      await store.put(
        owner: owner,
        resource: resource,
        id: id,
        data: {'id': id, 'name': id, 'city': city, 'start_date': date},
      );
    }
    Future<OfflineMemoryPage> page(int offset) => store.readMemoryBrowserPage(
      owner: owner,
      search: ModelOfflineMemorySearch(
        keywords: '',
        labels: (free: '', pay: '', indoor: '', outdoor: ''),
      ),
      offset: offset,
      limit: 1,
      city: null,
      cities: const {'台北', '新北'},
      includeCounts: offset == 0,
    );
    final first = await page(0);
    expect(first.rows.single['id'], 'one');
    expect(first.cityCounts, {'台北': 1, '新北': 1, '台中': 1});
    expect((await page(1)).rows.single['id'], 'two');
    expect((await page(2)).rows, isEmpty);
  });

  test(
    'reuses the same read-only snapshot without cloning every row',
    () async {
      await put('one');
      final first = await read();
      final second = await read();
      expect(identical(first, second), true);
      expect(() => first.add({}), throwsUnsupportedError);
      expect(() => first.single['name'] = 'changed', throwsUnsupportedError);
      final upper = await store.readOnlyRows(
        owner: owner.toUpperCase(),
        resource: resource,
      );
      expect(identical(first, upper), true);
    },
  );

  test('legacy mutable list does not change cached row fields', () async {
    await put('one');
    final mutable = await store.list(owner: owner, resource: resource);
    mutable.single['name'] = 'changed';
    mutable.clear();
    expect((await read()).single['name'], 'one');
  });

  test(
    'put and delete invalidate snapshots without changing an older snapshot',
    () async {
      await put('one');
      final old = await read();
      await put('two');
      final added = await read();
      expect(identical(old, added), false);
      expect(old.length, 1);
      expect(added.length, 2);
      await store.delete(owner: owner, resource: resource, id: 'one');
      expect((await read()).single['id'], 'two');
      expect(added.length, 2);
    },
  );

  test(
    'updates invalidate cached data and preserve account/resource boundaries',
    () async {
      await put('one');
      await put('other', account: 'two@example.com');
      await put('calendar', table: 'calendar_events');
      final first = await read();
      await store.put(
        owner: owner,
        resource: resource,
        id: 'one',
        data: {'id': 'one', 'name': 'updated'},
      );
      expect((await read()).single['name'], 'updated');
      expect(first.single['name'], 'one');
      expect(
        (await store.readOnlyRows(
          owner: 'two@example.com',
          resource: resource,
        )).single['id'],
        'other',
      );
      expect(
        (await store.readOnlyRows(
          owner: owner,
          resource: 'calendar_events',
        )).single['id'],
        'calendar',
      );
    },
  );

  test(
    'deletion and clearing owner records invalidate cached snapshots',
    () async {
      await put('one');
      await put('two');
      await read();
      await store.delete(owner: owner, resource: resource, id: 'one');
      expect((await read()).single['id'], 'two');
      await store.deleteAllRecords(owner: owner);
      expect(await read(), isEmpty);
    },
  );

  test('concurrent readers share a snapshot', () async {
    await put('one');
    final results = await Future.wait([read(), read(), read()]);
    expect(identical(results[0], results[1]), true);
    expect(identical(results[1], results[2]), true);
  });
}
