import 'dart:async';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/pages/home/controller_personal_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:sembast/sembast_memory.dart';

class _Auth extends ControllerAuth {
  String account = 'first@example.test';
  DataStorageLocation storage = DataStorageLocation.local;

  @override
  String get currentAccount => account;
  @override
  bool get isLoggedIn => true;
  @override
  bool get accountVerificationBlocked => false;
  @override
  DataStorageLocation get preferredStorage => storage;
}

class _Exporter implements ServiceExportPlatform {
  Uint8List? bytes;
  String? filename;
  @override
  Future<String> exportFile(String filename, Uint8List bytes) async {
    this.filename = filename;
    this.bytes = bytes;
    return filename;
  }
}

class _WaitingStore extends LocalDataStore {
  _WaitingStore(super.database) : super.withDatabase();

  final readStarted = Completer<void>();
  final release = Completer<void>();
  final owners = <String>[];

  @override
  Future<({List<Map<String, dynamic>> rows, String? nextId})>
  readLocalExportPage({
    required String owner,
    required String resource,
    required Iterable<String> fields,
    String? afterId,
  }) async {
    owners.add(owner);
    if (!readStarted.isCompleted) readStarted.complete();
    await release.future;
    return super.readLocalExportPage(
      owner: owner,
      resource: resource,
      fields: fields,
      afterId: afterId,
    );
  }
}

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  test(
    'empty settings export does not create a summary-only workbook',
    () async {
      final db = await databaseFactoryMemory.openDatabase(
        'empty-device-export',
      );
      addTearDown(db.close);
      final auth = _Auth();
      final controller = ControllerPersonalExport(
        store: LocalDataStore.withDatabase(db),
      );
      addTearDown(auth.dispose);
      addTearDown(controller.dispose);
      final exporter = _Exporter();
      final result = await controller.export(
        auth: auth,
        scope: ControllerPersonalExport.scopeOf(auth),
        exporter: exporter,
        loc: loc,
        skipEmptyDeviceFile: true,
      );
      expect(result.status, FileExportStatus.empty);
      expect(exporter.filename, isNull);
    },
  );
  test('signed-in local export pages over only the selected owner', () async {
    final db = await databaseFactoryMemory.openDatabase('signed-device-export');
    addTearDown(db.close);
    final store = LocalDataStore.withDatabase(db);
    final auth = _Auth();
    final controller = ControllerPersonalExport(store: store);
    addTearDown(auth.dispose);
    addTearDown(controller.dispose);
    for (var i = 0; i <= 128; i++) {
      final id = 'event-${1000 + i}';
      await store.put(
        owner: auth.account,
        resource: 'memory_trace',
        id: id,
        data: {
          'id': id,
          'name': 'Own $id',
          'master_graph_url': 'original-image',
        },
      );
    }
    await store.put(
      owner: 'another@example.test',
      resource: 'memory_trace',
      id: 'private',
      data: {'id': 'private', 'name': 'Other account private row'},
    );
    final exporter = _Exporter();
    final result = await controller.export(
      auth: auth,
      scope: ControllerPersonalExport.scopeOf(auth),
      exporter: exporter,
      loc: loc,
    );
    expect(result.status, FileExportStatus.success);
    expect(exporter.filename, startsWith('life_pilot_device_'));
    final cells = Excel.decodeBytes(exporter.bytes!).tables.values
        .expand((sheet) => sheet.rows)
        .expand((row) => row)
        .map((cell) => cell?.value.toString())
        .toList();
    expect(
      cells,
      containsAll(['Own event-1000', 'Own event-1128', loc.dataStorageLocal]),
    );
    expect(cells, isNot(contains('Other account private row')));
    expect(cells, isNot(contains('original-image')));
  });

  for (final changeAccount in [true, false]) {
    test(
      'changed scope does not write the workbook (account=$changeAccount)',
      () async {
        final db = await databaseFactoryMemory.openDatabase(
          'changed-device-export',
        );
        addTearDown(db.close);
        final store = _WaitingStore(db);
        final auth = _Auth();
        final controller = ControllerPersonalExport(store: store);
        addTearDown(auth.dispose);
        addTearDown(controller.dispose);
        final exporter = _Exporter();
        final pending = controller.export(
          auth: auth,
          scope: ControllerPersonalExport.scopeOf(auth),
          exporter: exporter,
          loc: loc,
        );
        await store.readStarted.future;
        if (changeAccount) {
          auth.account = 'second@example.test';
        } else {
          auth.storage = DataStorageLocation.cloud;
        }
        store.release.complete();
        expect((await pending).status, FileExportStatus.failed);
        expect(store.owners, ['first@example.test']);
        expect(exporter.bytes, isNull);
      },
    );
  }
}
