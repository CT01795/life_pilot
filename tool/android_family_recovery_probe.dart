// Physical two-device smoke test. Build only with the isolated debug app ID.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_recovery.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/family_handbook/service_family_recovery.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final directory = await getApplicationSupportDirectory();
  final database = databaseFactoryIo.openDatabase('${directory.path}/probe.db');
  final source = RepositoryFamilyDevice(database, 'source');
  final target = RepositoryFamilyDevice(database, 'target');
  const owner =
      '0000000000000000000000000000000000000000000000000000000000000001';
  runApp(
    MaterialApp(
      home: _Probe(
        directory: directory,
        source: RepositoryFamilyVault(owner, source, source),
        target: RepositoryFamilyVault(owner, target, target),
        device: const ServiceFamilyRecoveryDevice(owner),
      ),
    ),
  );
}

class _Probe extends StatefulWidget {
  const _Probe({
    required this.directory,
    required this.source,
    required this.target,
    required this.device,
  });
  final Directory directory;
  final RepositoryFamilyVault source, target;
  final ServiceFamilyRecoveryDevice device;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  static const location = FamilyStorage.device;
  static const oldPassword = 'synthetic-source-password';
  static const newPassword = 'synthetic-target-password';
  static const text = 'Synthetic physical-device smoke test';
  final factor = List.filled(72, 'a').join();
  bool _busy = false;
  String _status = 'Ready';
  File _file(String name) => File('${widget.directory.path}/$name');

  void _check() {
    if (!mounted) throw StateError('Probe closed');
  }

  Future<void> _run(String step, Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = 'Running: $step';
    });
    var status = 'PASS: $step';
    try {
      await action();
    } on PlatformException catch (error) {
      status = 'STOP: $step (${error.code})';
    } catch (error, trace) {
      status = 'FAIL: $step (${error.runtimeType})';
      for (final line in trace.toString().split('\n').take(6)) {
        debugPrint('RECOVERY_PROBE_TRACE $line');
      }
    }
    debugPrint('RECOVERY_PROBE $status');
    if (mounted) {
      setState(() {
        _busy = false;
        _status = status;
      });
    }
  }

  Future<void> _pair() async {
    final key = await widget.device.publicKey();
    await _file(
      'probe-public.b64',
    ).writeAsString(base64Encode(key), flush: true);
  }

  Future<void> _prepare() async {
    final publicKey = base64Decode(
      (await _file('probe-recipient.b64').readAsString()).trim(),
    );
    if (!await widget.source.exists(location)) {
      await widget.source.create(location, oldPassword, _check);
      final date = DateTime(2026, 12, 21);
      await widget.source.save(
        location,
        FamilyRecord(
          id: 'probe-record',
          templateId: 'family',
          recordDate: date,
          createdAt: date,
          updatedAt: date,
          values: const {'note': text},
        ),
        null,
        _check,
      );
    } else {
      await widget.source.list(location, oldPassword, _check);
    }
    final backup = await widget.source.createRecoveryBackup(
      location,
      ServiceFamilyRecoveryDevice.fingerprint(publicKey),
      (_, _) async => factor,
      (secret) => widget.device.wrap(publicKey, secret),
      _check,
    );
    await _file(
      'probe-outgoing.b64',
    ).writeAsString(base64Encode(backup.encode()), flush: true);
    widget.source.clearSessionKey();
  }

  Future<void> _recover() async {
    final bytes = base64Decode(
      (await _file('probe-incoming.b64').readAsString()).trim(),
    );
    final backup = FamilyRecoveryBackup.decode(bytes);
    final key = await widget.device.publicKey();
    if (ServiceFamilyRecoveryDevice.fingerprint(key) != backup.fingerprint) {
      throw const FormatException('Wrong device');
    }
    await widget.device.save(bytes);
    final stored = FamilyRecoveryBackup.decode((await widget.device.read())!);
    if (!await widget.target.recoveryAlreadySaved(stored, _check)) {
      await widget.target.restoreRecoveryBackup(
        location, stored, factor, widget.device.unwrap, newPassword, _check,
      );
    }
    final rows = await widget.target.list(location, newPassword, _check);
    final record = await widget.target.read(location, rows.single, _check);
    if (record.values['note'] != text) throw StateError('Unexpected record');
    widget.target.clearSessionKey();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recovery Probe · synthetic only')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(_status),
        FilledButton(
          onPressed: _busy ? null : () => _run('pair', _pair),
          child: const Text('1. Pair backup phone'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _run('prepare', _prepare),
          child: const Text('2. Prepare synthetic backup'),
        ),
        FilledButton(
          onPressed: _busy ? null : () => _run('restore', _recover),
          child: const Text('3. Authenticate and restore'),
        ),
      ],
    ),
  );
}
