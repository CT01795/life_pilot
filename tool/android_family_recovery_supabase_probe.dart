// Debug-only, isolated Android app ID. Only synthetic device vaults.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/apps/config_app.dart';
import 'package:life_pilot/family_handbook/controller_family_recovery.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/model_family_recovery.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/family_handbook/service_family_recovery.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('FAMILY_PROBE_SUPABASE_URL');
  const providedKey = String.fromEnvironment('FAMILY_PROBE_PUBLISHABLE_KEY');
  const allowProduction = bool.fromEnvironment('FAMILY_PROBE_PRODUCTION');
  final uri = Uri.tryParse(url);
  if (!kDebugMode ||
      uri == null ||
      uri.scheme != 'https' ||
      !uri.host.endsWith('.supabase.co') ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      (!allowProduction && !providedKey.startsWith('sb_publishable_')) ||
      (uri.host == Uri.parse(SupabaseConfig.url).host) != allowProduction) {
    throw StateError('Invalid Supabase recovery test configuration');
  }
  final directory = await getApplicationSupportDirectory();
  final database = databaseFactoryIo.openDatabase(
    '${directory.path}/supabase-recovery-${uri.host}.db',
  );
  runApp(
    MaterialApp(
      home: _Probe(
        client: SupabaseClient(
          url,
          allowProduction ? SupabaseConfig.anonKey : providedKey,
        ),
        directory: directory,
        database: database,
        host: uri.host,
        production: allowProduction,
      ),
    ),
  );
}

class _Probe extends StatefulWidget {
  const _Probe({
    required this.client,
    required this.directory,
    required this.database,
    required this.host,
    required this.production,
  });
  final SupabaseClient client;
  final Directory directory;
  final Future<Database> database;
  final String host;
  final bool production;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  static const _here = FamilyStorage.device;
  static const _old = 'synthetic-only-source-password';
  static const _new = 'synthetic-only-recovered-password';
  static const _text = 'Synthetic Supabase cross-device recovery check';
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _account;
  bool _busy = false;
  String _status = '請在手機輸入測試登入資料';

  String get _owner => sha256
      .convert(utf8.encode('synthetic-probe/${widget.host}/$_account'))
      .toString();

  RepositoryFamilyVault _vault(String slot) {
    final store = RepositoryFamilyDevice(widget.database, '$_owner/$slot');
    return RepositoryFamilyVault(_owner, store, store);
  }

  ControllerFamilyRecovery _controller(RepositoryFamilyVault vault) =>
      ControllerFamilyRecovery(
        vault,
        ServiceFamilyRecoveryDevice(_owner),
        ServiceFamilyRecoveryReview(widget.client, _account!),
      );

  File _file(String name) => File('${widget.directory.path}/e2e-$name.b64');

  void _check() {
    if (!mounted ||
        _account == null ||
        widget.client.auth.currentUser?.id != _account) {
      throw StateError('Probe account changed');
    }
  }

  Future<void> _run(String step, Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _status = '處理中：$step';
    });
    var status = 'PASS: $step';
    try {
      await action();
    } on PostgrestException catch (error) {
      status = 'FAIL: $step (database ${error.code})';
    } on PlatformException catch (error) {
      status = 'STOP: $step (${error.code})';
    } on AuthException {
      status = 'FAIL: 登入失敗，請確認測試帳號';
    } catch (error) {
      status = 'FAIL: $step (${error.runtimeType})';
    }
    debugPrint('RECOVERY_SUPABASE_PROBE $status');
    if (mounted) {
      setState(() {
        _busy = false;
        _status = status;
      });
    }
  }

  Future<void> _signIn() async {
    final session = await widget.client.auth.signInWithPassword(
      email: _email.text.trim(),
      password: _password.text,
    );
    _password.clear();
    _account = session.user?.id;
    _check();
  }

  Future<void> _pair() async {
    _check();
    final key = await _controller(_vault('target')).pairingKey();
    _check();
    await _file('public').writeAsString(base64Encode(key), flush: true);
  }

  Future<void> _backup() async {
    _check();
    final pair = base64Decode((await _file('recipient').readAsString()).trim());
    final outgoing = _file('outgoing');
    if (await outgoing.exists()) {
      final previous = FamilyRecoveryBackup.decode(
        base64Decode((await outgoing.readAsString()).trim()),
      );
      final fingerprint = ServiceFamilyRecoveryDevice.fingerprint(pair);
      if (previous.fingerprint != fingerprint) {
        throw StateError('Use a fresh isolated probe');
      }
      final service = ServiceFamilyRecoveryReview(widget.client, _account!);
      if (!await service.verify(previous.id, fingerprint, previous.encode())) {
        throw StateError('The single synthetic backup has already been used');
      }
      return;
    }
    final vault = _vault('source');
    try {
      if (!await vault.exists(_here)) {
        await vault.create(_here, _old, _check);
        final date = DateTime(2026, 12, 21);
        await vault.save(
          _here,
          FamilyRecord(
            id: 'synthetic-record',
            templateId: 'family',
            recordDate: date,
            createdAt: date,
            updatedAt: date,
            values: const {'note': _text},
          ),
          null,
          _check,
        );
      } else {
        await vault.list(_here, _old, _check);
      }
      final bytes = await _controller(
        vault,
      ).prepareTransfer(_here, pair, _check);
      await outgoing.writeAsString(base64Encode(bytes), flush: true);
    } finally {
      vault.clearSessionKey();
    }
  }

  Future<void> _request() async {
    _check();
    final vault = _vault('target');
    if (await vault.exists(_here)) {
      throw StateError('Use a fresh isolated probe');
    }
    final controller = _controller(vault);
    final backup = await controller.install(
      base64Decode((await _file('incoming').readAsString()).trim()),
      _check,
    );
    final request = await controller.request(backup, _check);
    final verification = ServiceFamilyRecoveryReview(widget.client, _account!);
    // Query the actual gate but never apply a recovery from the "pending" step,
    // even if this button is pressed a second time after somebody approved it.
    if (await verification.release(request, backup.id, backup.fingerprint) !=
            null ||
        await vault.exists(_here)) {
      throw StateError('Unapproved restore was not blocked');
    }
    _check();
    await _file('pending-verified').writeAsString(backup.id, flush: true);
  }

  Future<void> _approve() async {
    _check();
    final backup = FamilyRecoveryBackup.decode(
      base64Decode((await _file('outgoing').readAsString()).trim()),
    );
    final controller = _controller(_vault('source'));
    final requests = await controller.reviews();
    _check();
    final request = requests.singleWhere(
      (row) =>
          row['vault_id'] == backup.vault &&
          row['device_fingerprint'] == backup.fingerprint &&
          row['status'] == 'pending' &&
          row['can_review'] == true,
    );
    await controller.review(request['id'] as String, true);
    if (request['owner_id'] != _account) {
      // A separate reviewer can only list other users' pending requests.
      // The owner verifies the approved result directly on the backup phone.
      return;
    }
    final confirmed = await controller.reviews();
    if (!confirmed.any(
      (row) => row['id'] == request['id'] && row['status'] == 'approved',
    )) {
      throw StateError('Approval was not observed');
    }
  }

  Future<void> _restore() async {
    _check();
    final vault = _vault('target');
    final controller = _controller(vault);
    try {
      if (!await vault.exists(_here)) {
        final backup = await controller.read(_check);
        if (backup == null ||
            (await _file('pending-verified').readAsString()).trim() !=
                backup.id ||
            await controller.restore(backup, _new, _check) != true) {
          throw StateError('Restore or cleanup did not complete');
        }
      } else {
        final leftover = await controller.read(_check);
        if (leftover != null) {
          if (!await controller.cleanupPending(leftover, _check)) {
            throw StateError('Unexpected device vault');
          }
          await controller.finish(leftover, _check);
        }
      }
      try {
        await vault.list(_here, _old, _check);
        throw StateError('Old password still works');
      } on FamilyVaultException catch (error) {
        if (error.reason != FamilyVaultError.password) rethrow;
      }
      final rows = await vault.list(_here, _new, _check);
      final record = await vault.read(_here, rows.single, _check);
      if (record.values['note'] != _text ||
          await controller.read(_check) != null) {
        throw StateError('Wrong record or cleanup incomplete');
      }
    } finally {
      vault.clearSessionKey();
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.production ? '正式環境・合成測試' : '測試環境・合成測試')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(widget.host),
        Text(_status),
        if (_account == null) ...[
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: '登入信箱'),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '登入密碼'),
          ),
          FilledButton(
            onPressed: _busy ? null : () => _run('login', _signIn),
            child: const Text('登入'),
          ),
        ] else
          for (final step in [
            ('pair', '1. Pair backup phone', _pair),
            ('backup', '2. Prepare synthetic backup', _backup),
            ('request', '3. Request and verify blocked', _request),
            ('review', '4. Approve synthetic request', _approve),
            ('restore', '5. Authenticate and restore', _restore),
          ])
            FilledButton(
              onPressed: _busy ? null : () => _run(step.$1, step.$3),
              child: Text(step.$2),
            ),
      ],
    ),
  );
}
