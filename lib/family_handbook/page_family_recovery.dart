import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/widgets/widgets_route_scope.dart';
import 'controller_family_recovery.dart';
import 'model_family_recovery.dart';
import 'repository_family_vault.dart';
import 'service_family_recovery.dart';

class PageFamilyRecovery extends StatefulWidget {
  const PageFamilyRecovery({
    super.key,
    required this.controller,
    required this.valid,
  });

  final ControllerFamilyRecovery controller;
  final bool Function() valid;

  @override
  State<PageFamilyRecovery> createState() => _PageFamilyRecoveryState();
}

class _PageFamilyRecoveryState extends State<PageFamilyRecovery> {
  bool _busy = false;
  bool _cleanupPending = false;
  String? _message;
  Uint8List? _pairingKey;
  FamilyRecoveryBackup? _backup;
  List<Map<String, dynamic>>? _reviews;

  ControllerFamilyRecovery get _controller => widget.controller;

  void _guard() {
    if (!mounted || !widget.valid()) {
      throw const FamilyVaultException(FamilyVaultError.unavailable);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _run(() async {
        _backup = await _controller.read(_guard);
        if (_backup case final backup?) {
          _cleanupPending = await _controller.cleanupPending(backup, _guard);
        }
      }),
    );
  }

  Future<void> _run(Future<void> Function() work) async {
    if (!mounted || !widget.valid() || _busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await work();
    } on FamilyVaultException catch (error) {
      if (mounted && widget.valid()) {
        _message = error.reason == FamilyVaultError.conflict
            ? '原位置有其他手冊或較新的資料，沒有覆蓋。請確認儲存位置與備份版本。'
            : '這次操作已停止，未開啟手冊。';
      }
    } on FormatException {
      if (mounted && widget.valid()) _message = '副本格式不正確，或不是給這台備用裝置的副本。';
    } on PlatformException {
      if (mounted && widget.valid()) {
        _message = '裝置驗證未完成。請確認 Android 螢幕鎖與硬體安全功能。';
      }
    } on MissingPluginException {
      if (mounted && widget.valid()) {
        _message = '此功能需要支援安全金鑰的 Android 11 或更新版本。';
      }
    } catch (_) {
      if (mounted && widget.valid()) _message = '目前無法完成。請確認登入狀態及連線後重試。';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String description) async =>
      await showProtectedDialog<bool>(
        context: context,
        scope: WidgetsRouteScope.maybeOf(context),
        builder: (dialog) => AlertDialog(
          title: Text(title),
          content: Text(description),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('確認'),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _install() => _run(() async {
    if (!await _confirm(
      '在這台備用裝置保存加密副本？',
      '加密副本只保存在此裝置的 App 內，不上傳雲端。'
          '若這裡已有副本，確認後會以新檔取代舊副本。',
    )) {
      return;
    }
    _guard();
    final picked = await FilePicker.platform.pickFiles(withReadStream: true);
    _guard();
    if (picked == null) return;
    final file = picked.files.single;
    if (file.size > familyBackupMaxBytes || file.readStream == null) {
      throw const FormatException('Invalid recovery file size');
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.readStream!) {
      _guard();
      if (bytes.length + chunk.length > familyBackupMaxBytes) {
        throw const FormatException('Invalid recovery file size');
      }
      bytes.add(chunk);
    }
    _backup = await _controller.install(bytes.takeBytes(), _guard);
    _message = '加密副本已保存在備用裝置。更新手冊後，請重新準備副本。';
  });

  Future<void> _restore(FamilyRecoveryBackup backup) => _run(() async {
    final password = await showProtectedDialog<String>(
      context: context,
      scope: WidgetsRouteScope.maybeOf(context),
      builder: (_) => const _RecoveryPassword(),
    );
    _guard();
    if (password == null) return;
    final result = await _controller.restore(backup, password, _guard);
    _guard();
    if (result == null) {
      _message = '尚未核准。請確認審核狀態後再試。';
      return;
    }
    _cleanupPending = !result;
    if (result) _backup = null;
    _message = result
        ? '已設定新文件密碼。請返回後用新密碼開啟手冊，再準備新的復原副本。'
        : '新文件密碼已儲存，但尚未結束舊的復原授權。請只重試清理。';
  });

  @override
  Widget build(BuildContext context) {
    final key = _pairingKey;
    final backup = _backup;
    return Scaffold(
      appBar: AppBar(title: const Text('可信任裝置復原')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '先在備用裝置準備配對資訊，再回原裝置解鎖手冊並準備加密副本。'
            '忘記文件密碼前未保存副本，管理員無法替你開啟手冊。',
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_message case final message?) Text(message),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    final value = await _controller.pairingKey();
                    _guard();
                    _pairingKey = value;
                  }),
            child: const Text('準備這台備用裝置'),
          ),
          if (key != null) ...[
            SelectableText(
              '裝置識別：${ServiceFamilyRecoveryDevice.fingerprint(key)}',
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => Clipboard.setData(
                      ClipboardData(text: base64Encode(key)),
                    ),
              child: const Text('複製配對資訊（不含密碼）'),
            ),
          ],
          OutlinedButton(
            onPressed: _busy || _cleanupPending ? null : _install,
            child: const Text('從此裝置匯入加密副本'),
          ),
          if (backup != null) ...[
            Text(
              '備份時間：${backup.createdAt.toLocal()}｜${backup.cloud ? '雲端手冊' : '本機手冊'}',
            ),
            if (_cleanupPending)
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await _controller.finish(backup, _guard);
                        _backup = null;
                        _cleanupPending = false;
                        _message = '舊復原副本與授權已清理。';
                      }),
                child: const Text('繼續清理'),
              )
            else ...[
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await _controller.request(backup, _guard);
                        _guard();
                        _message = '復原申請已送出。核准後請在這台裝置設定新密碼。';
                      }),
                child: const Text('向管理員申請復原'),
              ),
              FilledButton(
                onPressed: _busy ? null : () => _restore(backup),
                child: const Text('核准後設定新文件密碼'),
              ),
            ],
          ],
          const Divider(),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(() async {
                    final rows = await _controller.reviews();
                    _guard();
                    _reviews = rows;
                    if (rows.isEmpty) _message = '沒有可顯示的申請。';
                  }),
            child: const Text('查看復原申請'),
          ),
          for (final row in _reviews ?? const <Map<String, dynamic>>[])
            ListTile(
              title: Text(switch (row['status']) {
                'pending' => '待審核',
                'approved' => '已核准',
                'declined' => '未核准',
                _ => '已過期',
              }),
              subtitle: Text(
                '帳號：${row['owner_id']}\n裝置：${row['device_fingerprint']}',
              ),
              trailing: row['can_review'] == true
                  ? TextButton(
                      onPressed: _busy
                          ? null
                          : () => _run(() async {
                              if (!await _confirm(
                                '核准復原？',
                                '只能由已配對的備用裝置完成。若你是唯一管理員，系統會記錄是本人核准。',
                              )) {
                                return;
                              }
                              _guard();
                              await _controller.review(
                                row['id'] as String,
                                true,
                              );
                              _guard();
                              _reviews = await _controller.reviews();
                            }),
                      child: const Text('核准'),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _RecoveryPassword extends StatefulWidget {
  const _RecoveryPassword();

  @override
  State<_RecoveryPassword> createState() => _RecoveryPasswordState();
}

class _RecoveryPasswordState extends State<_RecoveryPassword> {
  final _first = TextEditingController();
  final _again = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _show = false;

  @override
  void dispose() {
    _first.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('設定新的文件密碼'),
    scrollable: true,
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _first,
            obscureText: !_show,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '新密碼（至少 12 字）'),
            validator: (text) =>
                text == null ||
                    text.trim().isEmpty ||
                    text.runes.length < 12 ||
                    text.runes.length > 256
                ? '請輸入 12–256 字'
                : null,
          ),
          TextFormField(
            controller: _again,
            obscureText: !_show,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: '再次輸入'),
            validator: (text) => text != _first.text ? '兩次密碼不一致' : null,
          ),
          CheckboxListTile(
            value: _show,
            onChanged: (value) => setState(() => _show = value == true),
            title: const Text('顯示密碼'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _first.text);
          }
        },
        child: const Text('確認'),
      ),
    ],
  );
}
