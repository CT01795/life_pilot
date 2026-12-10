import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_registration_storage.dart';
import 'package:life_pilot/auth/service_account_security.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';

class _Service extends ServiceAccountSecurity {
  final read = Completer<DataStorageLocation>();
  final writes = <DataStorageLocation>[];
  bool fail = false;

  @override
  Future<DataStorageLocation> readNewAccountStorage() => read.future;

  @override
  Future<DataStorageLocation> saveNewAccountStorage(
    DataStorageLocation value,
  ) async {
    writes.add(value);
    if (fail) throw StateError('not saved');
    return value;
  }
}

void main() {
  test('a choice does not change the server default until saved', () async {
    final service = _Service()..read.complete(DataStorageLocation.local);
    final controller = ControllerRegistrationStorage(service, () => true);
    addTearDown(controller.dispose);
    await controller.load();
    controller.select(DataStorageLocation.cloud);
    expect(service.writes, isEmpty);
    expect(controller.saved, DataStorageLocation.local);
    service.fail = true;
    await controller.save();
    expect(controller.failed, isTrue);
    expect(controller.saved, DataStorageLocation.local);
    expect(controller.selected, DataStorageLocation.cloud);
    service.fail = false;
    await controller.save();
    expect(controller.failed, isFalse);
    expect(controller.saved, DataStorageLocation.cloud);
  });

  test(
    'an administrator account change discards the late setting response',
    () async {
      var current = true;
      final service = _Service();
      final controller = ControllerRegistrationStorage(service, () => current);
      addTearDown(controller.dispose);
      final pending = controller.load();
      current = false;
      service.read.complete(DataStorageLocation.cloud);
      await pending;
      expect(controller.saved, isNull);
      await controller.save();
      expect(service.writes, isEmpty);
    },
  );
}
