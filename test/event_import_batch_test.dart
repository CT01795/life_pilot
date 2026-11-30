import 'package:excel/excel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/l10n/app_localizations_en.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _RecordingService extends ServiceEvent {
  final saved = <(EventItem, bool)>[];
  @override
  Future<void> saveEvent({
    required String currentAccount,
    required EventItem event,
    required bool isNew,
    required String tableName,
    String? originalAccount,
    bool? originalIsApproved,
  }) async {
    saved.add((event, isNew));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _RecordingService service;
  late List<Uri> reads;
  setUp(() async {
    service = _RecordingService();
    reads = [];
    final client = SupabaseClient(
      'https://example.supabase.co',
      'key',
      httpClient: MockClient((r) async {
        reads.add(r.url);
        return http.Response(
          '[{"id":"existing"}]',
          200,
          request: r,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    supabase = client;
    addTearDown(client.dispose);
  });

  Future<void> run(List<EventItem> rows, Set<String> ids) =>
      service.importEvents(
        account: 'test@example.com',
        tableName: TableNames.recommendEvents,
        storage: DataStorageLocation.cloud,
        rows: rows,
        sourceIds: ids,
        isCurrent: () => true,
      );

  test(
    'batch projects only supplied parent IDs and saves once per parent',
    () async {
      final row = EventItem(id: 'child', name: '  └ Child');
      await run(
        [
          EventItem(id: 'existing', name: 'First'),
          row,
          EventItem(id: 'also-list', name: 'Second'),
          EventItem(name: 'No supplied ID'),
        ],
        {'existing', 'also-list', 'child'},
      );
      expect(reads, hasLength(1));
      expect(reads.single.queryParameters['select'], 'id');
      expect(reads.single.queryParameters['id'], 'in.("existing","also-list")');
      expect(service.saved.map((saved) => saved.$2), [false, true, true]);
      expect(service.saved.first.$1.subEvents.single.name, 'Child');
      expect(row.name, '  └ Child');
    },
  );

  test('new rows skip lookups and orphan rows fail before writing', () async {
    await run([EventItem(name: 'New')], {});
    expect(reads, isEmpty);
    expect(service.saved.single.$2, isTrue);
    await expectLater(
      run([EventItem(name: '  └ Orphan')], {}),
      throwsFormatException,
    );
    expect(service.saved, hasLength(1));
  });

  test('Excel parser only records IDs actually provided by the source', () {
    final loc = AppLocalizationsEn();
    final codec = ServiceExportExcel();
    final bytes = codec.buildExcelBytes([
      EventItem(id: 'existing', name: 'Existing'),
      EventItem(id: '', name: 'New'),
    ], loc);
    final ids = <String>{};
    final rows = codec.parseExcel(
      Excel.decodeBytes(bytes).tables.values.first,
      loc,
      sourceIds: ids,
    );
    expect(ids, {'existing'});
    expect(rows, hasLength(2));
    expect(rows.last.id, isNotEmpty);
    expect(ids.contains(rows.last.id), isFalse);
  });

  test('CSV accepts an omitted ID column and numeric values', () {
    final loc = AppLocalizationsEn();
    final ids = <String>{};
    final rows = ServiceExportExcel().parseCsv(
      '${loc.excelColumnHeaderActivityName},${loc.excelColumnHeaderPriceMin}\r\nNew,25',
      loc,
      sourceIds: ids,
    );
    expect(ids, isEmpty);
    expect(rows.single.name, 'New');
    expect(rows.single.priceMin, 25);
  });

  test('cloud export uses only the dedicated lightweight RPC', () async {
    final events = await service.loadExcelExport(
      tableName: TableNames.recommendEvents,
      account: 'test@example.com',
      storage: DataStorageLocation.cloud,
    );
    expect(reads.single.pathSegments.last, 'get_event_excel_export');
    expect(events.single.id, 'existing');
    expect(events.single.masterGraphUrl, isNull);
  });
}
