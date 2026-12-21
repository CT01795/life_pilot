import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import 'controller_family_handbook.dart';
import 'model_family_handbook.dart';
import 'model_family_templates.dart';
import 'repository_family_vault.dart';
import 'service_family_export.dart';
import 'service_family_recovery.dart';
import 'widgets_family_date_dialog.dart';
import 'widgets_family_record_editor.dart';

class PageFamilyHandbook extends StatefulWidget {
  const PageFamilyHandbook({
    super.key,
    required this.controller,
    required this.accessChanges,
    required this.isAuthorized,
    this.onLockAccount,
    this.supportEmail,
    this.contactSupport,
    this.onOpenDeviceCopy,
    this.onOpenRecovery,
    this.onOpenCopyRecovery,
    this.prepareRecoveryBackup,
    this.title = familyHandbookTitle,
  });

  final ControllerFamilyHandbook controller;
  final Listenable accessChanges;
  final bool Function() isAuthorized;
  final VoidCallback? onLockAccount;
  final String? supportEmail;
  final Future<bool> Function()? contactSupport;
  final VoidCallback? onOpenDeviceCopy;
  final VoidCallback? onOpenRecovery;
  final VoidCallback? onOpenCopyRecovery;
  final Future<void> Function(Uint8List key)? prepareRecoveryBackup;
  final String title;

  @override
  State<PageFamilyHandbook> createState() => _PageFamilyHandbookState();
}

class _PageFamilyHandbookState extends State<PageFamilyHandbook>
    with WidgetsBindingObserver {
  final _visibility = ValueNotifier(0);
  late final _dialogChanges = Listenable.merge([
    _visibility,
    widget.accessChanges,
  ]);
  ControllerFamilyHandbook get _controller => widget.controller;
  int? _section;
  DateTime? _date;
  ({
    FamilyTemplate template,
    FamilyRecord? record,
    FamilyRecordIndex? entry,
    String? draftId,
  })?
  _editor;
  ({FamilyRecord record, FamilyRecordIndex entry})? _detail;
  String? _workingLabel;
  List<FamilyRecordIndex>? _filteredSource;
  (int?, DateTime?)? _filteredScope;
  List<FamilyRecordIndex> _filteredRows = const [];
  Timer? _veil;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.accessChanges.addListener(_permissionChanged);
    unawaited(_load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A desktop input-method switch or system popup can take focus briefly
    // without sending the app to the background. Keep the editor intact.
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _lock();
    }
  }

  void _permissionChanged() {
    if (!widget.isAuthorized()) _lock();
  }

  void _lock() {
    if (!mounted) return;
    _veil?.cancel();
    _visibility.value++;
    _controller.lock();
    setState(() {
      _editor = null;
      _detail = null;
      _workingLabel = null;
      _filteredSource = null;
      _filteredRows = const [];
    });
  }

  void _touchSensitiveView() {
    _veil?.cancel();
    _veil = Timer(const Duration(minutes: 3), _lock);
  }

  @override
  void dispose() {
    _veil?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    widget.accessChanges.removeListener(_permissionChanged);
    _visibility.dispose();
    super.dispose();
  }

  bool _current(int epoch) =>
      mounted && widget.isAuthorized() && _visibility.value == epoch;

  static String _message(Object error) => switch (error) {
    FamilyVaultException(reason: FamilyVaultError.password) => '文件密碼不正確。',
    FamilyVaultException(reason: FamilyVaultError.locked) => '請重新解鎖手冊。',
    FamilyVaultException(reason: FamilyVaultError.missing) => '此位置沒有手冊。',
    FamilyVaultException(reason: FamilyVaultError.conflict) =>
      '資料已在別處變更，或目的地有不同版本。未覆蓋資料，請重新解鎖後再確認。',
    FamilyVaultException(reason: FamilyVaultError.empty) =>
      '請至少填寫一項紀錄內容，或確認匯出範圍內有資料。',
    FamilyVaultException(reason: FamilyVaultError.cleanup) =>
      '請先處理舊位置的資料，再變更手冊。',
    _ => '目前無法完成。若手冊在雲端，請先確認連線。',
  };

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _load() => _perform(_controller.load);

  Future<void> _unlock() async {
    if (_controller.busy) return;
    final cancelPrefetch = _controller.prepareUnlockIndex();
    try {
      await _withPassword<void>(
        '請輸入文件密碼',
        _controller.unlockIndex,
        progress: '正在驗證密碼並讀取紀錄清單…',
        offerPasswordHelp: true,
      );
    } finally {
      cancelPrefetch();
    }
  }

  Future<void> _copyAsNew() async {
    final epoch = _visibility.value;
    if (!await _confirm(
          '複製為新手冊？',
          '會將原手冊的全部紀錄複製到此裝置，由你設定新文件密碼。'
              '不會修改、刪除或覆蓋原手冊，也不會上傳副本。',
        ) ||
        !_current(epoch) ||
        _controller.index == null) {
      return;
    }
    await _withPassword<void>(
      '設定新手冊的文件密碼',
      _controller.copyAsNew,
      create: true,
      progress: '正在建立加密副本…',
      onSuccess: (_) => _notice('已複製為新手冊。可點「開啟新手冊」查看。'),
    );
  }

  Future<void> _showPasswordHelp() async {
    final epoch = _visibility.value;
    final email = widget.supportEmail;
    final contact = widget.contactSupport;
    final openMail = await _dialog<bool>(
      (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('忘記文件密碼'),
        content: Text(
          '這不是登入密碼。若事先設定可信任裝置並保存加密副本，請在備用裝置申請復原。'
          '未事先備份的舊手冊，管理員也不能替你開啟。'
          '若另一台裝置仍開著手冊，請先匯出需要的紀錄，也可查看先前匯出的檔案。'
          '請勿刪除或覆蓋舊資料，也不要在郵件中附上密碼、PIN 或手冊內容。'
          '${email == null ? '' : '\n\n聯絡信箱：$email'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('關閉'),
          ),
          if (contact != null)
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('開啟郵件草稿'),
            ),
        ],
      ),
    );
    if (openMail != true || contact == null || !_current(epoch)) return;
    var opened = false;
    try {
      opened = await contact();
    } catch (_) {
      // The help dialog already provides a manual contact address.
    }
    if (!opened && _current(epoch)) _notice('無法開啟郵件應用程式，請使用聯絡信箱自行寄信。');
  }

  Future<void> _prepareRecoveryBackup() async {
    final prepare = widget.prepareRecoveryBackup;
    if (prepare == null) return;
    final epoch = _visibility.value;
    var pairing = '';
    final input = await _dialog<String>(
      (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('輸入備用裝置的配對資訊'),
        content: TextField(
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (value) => pairing = value,
          decoration: const InputDecoration(labelText: '貼上備用手機顯示的配對資訊'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, pairing),
            child: const Text('下一步'),
          ),
        ],
      ),
    );
    if (input == null || !_current(epoch)) return;
    late final Uint8List key;
    try {
      if (input.trim().length > 800) throw const FormatException();
      key = base64Decode(input.trim());
      if (key.isEmpty || key.length > 600) throw const FormatException();
    } on FormatException {
      _notice('配對資訊格式不正確。');
      return;
    }
    final fingerprint = ServiceFamilyRecoveryDevice.fingerprint(key);
    if (!await _confirm(
          '確認備用裝置',
          '請核對兩台手機顯示的裝置識別完全相同：\n$fingerprint\n\n'
              '確認後會產生一份加密傳輸檔，放在本機「下載」資料夾。請直接轉到備用裝置，'
              '勿上傳到雲端。匯入成功後，可刪除兩台手機「下載」內的傳輸檔。',
        ) ||
        !_current(epoch)) {
      return;
    }
    await _perform(
      () => prepare(key),
      progress: '正在準備加密副本…',
      onSuccess: (_) => _notice('已儲存到本機「下載」。請傳到備用裝置並匯入。'),
    );
  }

  Future<T?> _dialog<T>(WidgetBuilder builder) async {
    final epoch = _visibility.value;
    if (!_current(epoch)) return null;
    final result = await showDialog<T>(
      context: context,
      builder: (dialog) => ListenableBuilder(
        listenable: _dialogChanges,
        builder: (_, _) {
          if (_current(epoch)) return builder(dialog);
          final route = ModalRoute.of(dialog);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (route != null && route.isActive && !_current(epoch)) {
              route.navigator?.removeRoute(route);
            }
          });
          return const SizedBox.shrink();
        },
      ),
    );
    return _current(epoch) ? result : null;
  }

  Future<bool> _confirm(String title, String message) async =>
      await _dialog<bool>(
        (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('確認'),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _withPassword<T>(
    String purpose,
    Future<T> Function(String password) action, {
    bool create = false,
    bool allowEmpty = false,
    bool offerPasswordHelp = false,
    String? progress,
    void Function(T)? onSuccess,
  }) async {
    if (_controller.busy) return;
    final epoch = _visibility.value;
    final password = await _dialog<String>(
      (_) => _PasswordDialog(
        title: purpose,
        create: create,
        allowEmpty: allowEmpty,
        onHelp: offerPasswordHelp ? _showPasswordHelp : null,
      ),
    );
    if (password == null || !_current(epoch)) return;
    await _perform(
      () => action(password),
      progress: progress,
      onSuccess: onSuccess,
    );
  }

  Future<void> _perform<T>(
    Future<T> Function() action, {
    String? progress,
    void Function(T)? onSuccess,
  }) async {
    final epoch = _visibility.value;
    if (!_current(epoch) || _controller.busy) return;
    if (_controller.index != null) _touchSensitiveView();
    if (progress != null) setState(() => _workingLabel = progress);
    try {
      final value = await action();
      if (_current(epoch)) {
        if (_controller.index != null) _touchSensitiveView();
        onSuccess?.call(value);
      }
    } catch (error) {
      if (_current(epoch)) {
        if (error is FamilyVaultException &&
            (error.reason == FamilyVaultError.locked ||
                error.reason == FamilyVaultError.missing)) {
          _lock();
        }
        _notice(_message(error));
      }
    } finally {
      if (progress != null && _current(epoch)) {
        setState(() => _workingLabel = null);
      }
    }
  }

  Future<void> _open(FamilyRecordIndex entry, {required bool edit}) => _perform(
    () async {
      final detail = _detail;
      if (edit &&
          detail != null &&
          detail.entry.id == entry.id &&
          detail.entry.version == entry.version) {
        return detail.record;
      }
      return _controller.read(entry);
    },
    progress: '正在讀取紀錄…',
    onSuccess: (record) {
      final template = familyTemplatesById[record.templateId];
      if (template == null) return;
      _touchSensitiveView();
      setState(() {
        if (edit) {
          _detail = null;
          _editor = (
            template: template,
            record: record,
            entry: entry,
            draftId: null,
          );
        } else {
          _detail = (record: record, entry: entry);
        }
      });
    },
  );

  Future<void> _add() async {
    if (!widget.isAuthorized() ||
        _controller.busy ||
        _controller.cleanupPending ||
        _controller.index == null ||
        _controller.hasVault != true) {
      return;
    }
    final visibility = _visibility.value;
    final options = <Object>[
      for (final section in familySections)
        if (_section == null || section.number == _section) ...[
          section,
          ...familyTemplates.where((item) => item.section == section.number),
        ],
    ];
    final template = options.length == 2 && options.last is FamilyTemplate
        ? options.last as FamilyTemplate
        : await _dialog<FamilyTemplate>(
            (context) => AlertDialog(
              title: const Text('選擇紀錄範本'),
              contentPadding: EdgeInsets.zero,
              content: SizedBox(
                width: 360,
                height: MediaQuery.sizeOf(context).height * .50,
                child: ListView.builder(
                  itemCount: options.length,
                  itemBuilder: (_, i) => switch (options[i]) {
                    final FamilySection section => Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: Text(section.label),
                    ),
                    final FamilyTemplate template => SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, template),
                      child: Text(template.title),
                    ),
                    _ => const SizedBox.shrink(),
                  },
                ),
              ),
            ),
          );
    if (template == null ||
        !mounted ||
        !widget.isAuthorized() ||
        _visibility.value != visibility) {
      return;
    }
    _touchSensitiveView();
    setState(
      () => _editor = (
        template: template,
        record: null,
        entry: null,
        draftId: const Uuid().v4(),
      ),
    );
  }

  Future<void> _delete(FamilyRecordIndex entry) async {
    if (!await _confirm(
      '刪除這筆紀錄？',
      '只刪除目前儲存位置的這一筆。另一個位置若有加密副本、或先前已匯出的檔案，不會一併刪除。',
    )) {
      return;
    }
    await _perform<void>(
      () => _controller.delete(entry),
      onSuccess: (_) {
        setState(() => _detail = null);
        _notice('已刪除紀錄');
      },
    );
  }

  Future<void> _switchStorage() async {
    final next = _controller.location == FamilyStorage.device
        ? FamilyStorage.cloud
        : FamilyStorage.device;
    final target = next == FamilyStorage.cloud ? '雲端' : '此裝置';
    if (!await _confirm(
      '手冊切換至$target？',
      '只搬移本手冊。完整驗證新位置的加密資料後，將刪除舊位置的手冊，只留新位置。若任何一邊有不同的修改，不會覆蓋或刪除。其他模組及已匯出的檔案不受影響。',
    )) {
      return;
    }
    void moved(void _) {
      _notice(
        _controller.cleanupPending ? '已切換至$target；舊位置尚未確認刪除。' : '手冊已切換至$target',
      );
    }

    if (_controller.hasVault == false) {
      await _withPassword<void>(
        '若目的地已有手冊，請輸入其文件密碼',
        (password) => _controller.switchStorage(next, password),
        progress: '正在搬移並核對手冊…',
        allowEmpty: true,
        onSuccess: moved,
      );
    } else {
      await _perform<void>(
        () => _controller.switchStorage(next),
        progress: '正在搬移並核對手冊…',
        onSuccess: moved,
      );
    }
  }

  Future<void> _retryCleanup() async {
    const progress = '正在核對並清理舊資料…';
    void cleaned(void _) => _notice(
      _controller.cleanupPending
          ? '無法安全刪除舊位置：連線未完成，或兩邊的資料已有異動。'
          : '已確認舊位置不再保留手冊',
    );
    if (_controller.index == null) {
      await _withPassword<void>(
        '刪除舊位置前請輸入文件密碼',
        (password) async {
          await _controller.unlockIndex(password);
          if (_controller.index != null) await _controller.retryCleanup();
        },
        progress: progress,
        onSuccess: cleaned,
      );
    } else {
      await _perform<void>(
        () => _controller.retryCleanup(),
        progress: progress,
        onSuccess: cleaned,
      );
    }
  }

  Future<void> _keepOldCopy() async {
    if (!await _confirm('暫時保留舊位置？', '取消此次清理，不刪除舊位置。你仍可繼續在新位置記錄。')) return;
    try {
      await _controller.keepOldCopy();
    } catch (error) {
      _notice(_message(error));
    }
  }

  Future<void> _export({FamilyRecordIndex? entry}) async {
    final format = await _dialog<FamilyExportFormat>(
      (dialog) => AlertDialog(
        title: const Text('匯出私人資料'),
        content: Text(
          '${entry != null ? '只匯出目前這筆紀錄。' : '匯出目前篩選範圍內的全部紀錄。'}'
          '匯出檔案不會加密，請確認保存位置，不要留在共用裝置或公開資料夾。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, FamilyExportFormat.json),
            child: const Text('JSON'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, FamilyExportFormat.html),
            child: const Text('HTML／列印'),
          ),
        ],
      ),
    );
    if (format == null) return;
    await _perform(
      () => _controller.export(
        format: format,
        id: entry?.id,
        section: entry == null ? _section : null,
        date: entry == null ? _date : null,
      ),
      progress: '正在準備匯出資料…',
      onSuccess: (path) {
        if (path != null) _notice('已匯出：$path');
      },
    );
  }

  Future<void> _closeSensitive() async {
    if (_editor != null && !await _confirm('離開編輯？', '未儲存的內容不會保留。')) return;
    if (!mounted) return;
    setState(() {
      _editor = null;
      _detail = null;
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      if (!widget.isAuthorized()) return const SizedBox.shrink();
      final editing = _editor;
      final detail = _detail;
      final home = editing == null && detail == null;
      final busy = _controller.busy;
      return PopScope(
        canPop: home,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !home) unawaited(_closeSensitive());
        },
        child: Scaffold(
          appBar: AppBar(
            leading: home ? null : BackButton(onPressed: _closeSensitive),
            title: Text(widget.title),
            actions: [
              if (home && _controller.supportsCloud)
                IconButton(
                  tooltip: '手冊儲存位置',
                  onPressed:
                      busy ||
                          _controller.cleanupPending ||
                          (_controller.index == null &&
                              _controller.hasVault != false)
                      ? null
                      : _switchStorage,
                  icon: const Icon(Icons.storage),
                ),
              if (home &&
                  _controller.storageStatus !=
                      FamilyHandbookStorageStatus.cloudSignInRequired)
                IconButton(
                  tooltip: '重新讀取儲存狀態',
                  onPressed: busy ? null : _load,
                  icon: const Icon(Icons.refresh),
                ),
              if (home && widget.onLockAccount != null)
                IconButton(
                  tooltip: '鎖定離線帳號',
                  onPressed: widget.onLockAccount,
                  icon: const Icon(Icons.logout),
                ),
              IconButton(
                tooltip: '鎖定手冊',
                onPressed: _lock,
                icon: const Icon(Icons.lock_outline),
              ),
            ],
            bottom: busy
                ? PreferredSize(
                    preferredSize: Size.fromHeight(
                      _workingLabel == null ? 3 : 28,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_workingLabel case final label?)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(label),
                            ),
                          ),
                        const LinearProgressIndicator(),
                      ],
                    ),
                  )
                : null,
          ),
          body: editing != null
              ? Listener(
                  onPointerDown: (_) => _touchSensitiveView(),
                  child: WidgetsFamilyRecordEditor(
                    template: editing.template,
                    existing: editing.record,
                    initialDate: _date,
                    enabled: !busy,
                    pickDate: _pickDate,
                    onChange: _touchSensitiveView,
                    onSave: (date, minute, uncertain, values) => _perform<void>(
                      () => _controller.save(
                        draftId: editing.draftId,
                        template: editing.template,
                        date: date,
                        minute: minute,
                        dateUncertain: uncertain,
                        input: values,
                        previous: editing.entry,
                      ),
                      onSuccess: (_) {
                        setState(() => _editor = null);
                        _notice('已儲存紀錄');
                      },
                    ),
                  ),
                )
              : detail != null
              ? Listener(
                  onPointerDown: (_) => _touchSensitiveView(),
                  child: _buildDetail(detail.record, detail.entry, busy),
                )
              : Listener(
                  onPointerDown: (_) {
                    if (_controller.index != null) _touchSensitiveView();
                  },
                  child: _buildList(busy),
                ),
        ),
      );
    },
  );

  Future<DateTime?> _pickDate(DateTime initial) =>
      _dialog<DateTime>((_) => WidgetsFamilyDateDialog(initialDate: initial));

  Widget _buildList(bool busy) {
    final list = _controller.index;
    final cloud = _controller.location == FamilyStorage.cloud;
    final scope = (_section, _date);
    if (!identical(_filteredSource, list) || _filteredScope != scope) {
      _filteredSource = list;
      _filteredScope = scope;
      _filteredRows =
          list?.where(_matchesFilter).toList(growable: false) ?? const [];
    }
    final filtered = _filteredRows;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list != null) ...[
          const Text(familyHandbookPurpose),
          const SizedBox(height: 8),
        ],
        Text('手冊目前儲存於：${cloud ? '雲端（加密）' : '此裝置（加密）'}。與其他模組的儲存設定分開。'),
        if (widget.onOpenRecovery != null)
          TextButton(
            onPressed: busy ? null : widget.onOpenRecovery,
            child: const Text('可信任裝置復原'),
          ),
        if (widget.onOpenCopyRecovery != null && !_controller.hasDeviceCopy)
          TextButton(
            onPressed: busy ? null : widget.onOpenCopyRecovery,
            child: const Text('復原複製的新手冊'),
          ),
        if (list != null && widget.prepareRecoveryBackup != null)
          TextButton(
            onPressed: busy || _controller.cleanupPending
                ? null
                : _prepareRecoveryBackup,
            child: const Text('準備備用裝置加密副本'),
          ),
        if (_controller.hasDeviceCopy && widget.onOpenDeviceCopy != null)
          OutlinedButton.icon(
            onPressed: busy ? null : widget.onOpenDeviceCopy,
            icon: const Icon(Icons.folder_open_outlined),
            label: const Text('開啟新手冊'),
          )
        else if (list != null && _controller.supportsCopy)
          OutlinedButton.icon(
            onPressed: busy || _controller.cleanupPending ? null : _copyAsNew,
            icon: const Icon(Icons.copy_outlined),
            label: const Text('複製為新手冊'),
          ),
        const SizedBox(height: 8),
        if (_controller.cleanupPending) ...[
          const Text('手冊已切到新位置，但尚未確認刪除舊位置。請處理舊資料後再新增、修改或刪除紀錄。'),
          if (!_controller.supportsCloud) const Text('請重新連線並登入，再按「繼續清理舊資料」。'),
          Wrap(
            children: [
              TextButton(
                onPressed: busy || !_controller.supportsCloud
                    ? null
                    : _retryCleanup,
                child: const Text('繼續清理舊資料'),
              ),
              TextButton(
                onPressed: busy ? null : _keepOldCopy,
                child: const Text('保留舊資料'),
              ),
            ],
          ),
        ],
        if (_controller.storageStatus ==
            FamilyHandbookStorageStatus.cloudSignInRequired)
          const Text('這本手冊目前在雲端，請連線登入後開啟或切換至此裝置。離線不會開啟舊副本。')
        else if (_controller.storageStatus ==
            FamilyHandbookStorageStatus.readFailed) ...[
          const Text('目前無法讀取手冊的儲存狀態，請重新讀取。'),
          OutlinedButton(
            onPressed: busy ? null : _load,
            child: const Text('重新讀取'),
          ),
        ] else if (_controller.hasVault == false) ...[
          const Text('先建立文件密碼（至少 12 字元）。未事先設定可信任裝置並保存副本，就無法復原忘記的密碼。'),
          FilledButton(
            onPressed: busy || _controller.cleanupPending
                ? null
                : () => _withPassword<void>(
                    '建立文件密碼',
                    _controller.create,
                    create: true,
                  ),
            child: const Text('建立手冊'),
          ),
        ] else if (list == null && _controller.hasVault == true)
          FilledButton(
            onPressed: busy ? null : _unlock,
            child: const Text('解鎖手冊'),
          )
        else if (list != null) ...[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: busy || _controller.cleanupPending ? null : _add,
                icon: const Icon(Icons.add),
                label: const Text('新增紀錄'),
              ),
              OutlinedButton.icon(
                onPressed: busy ? null : () => _export(),
                icon: const Icon(Icons.download),
                label: const Text('匯出篩選結果'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => _perform<void>(
                        _controller.refreshIndex,
                        progress: '正在讀取紀錄清單…',
                      ),
                child: const Text('更新清單'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          DropdownButton<int>(
            isExpanded: true,
            value: _section ?? -1,
            onChanged: (value) =>
                setState(() => _section = value == -1 ? null : value),
            items: [
              const DropdownMenuItem(value: -1, child: Text('全部類別')),
              for (final section in familySections)
                DropdownMenuItem(
                  value: section.number,
                  child: Text(section.label),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () async {
                  final date = await _pickDate(_date ?? DateTime.now());
                  if (date != null && mounted) setState(() => _date = date);
                },
                child: Text(_date == null ? '依事件日期篩選' : familyDateKey(_date!)),
              ),
              if (_date != null)
                TextButton(
                  onPressed: () => setState(() => _date = null),
                  child: const Text('清除日期'),
                ),
            ],
          ),
          const Divider(),
          if (filtered.isEmpty) const ListTile(title: Text('這個範圍目前沒有紀錄')),
        ],
        if (!busy &&
            _controller.storageStatus == FamilyHandbookStorageStatus.checking)
          OutlinedButton(onPressed: _load, child: const Text('重新讀取')),
      ],
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverToBoxAdapter(child: header),
        ),
        if (filtered.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (_, i) => _buildEntry(filtered[i], busy),
            ),
          ),
        if (list != null)
          const SliverPadding(
            padding: EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: Text(familyHandbookNotice)),
          ),
      ],
    );
  }

  bool _matchesFilter(FamilyRecordIndex row) {
    final template = familyTemplatesById[row.templateId];
    return template != null &&
        (_section == null || template.section == _section) &&
        (_date == null || DateUtils.isSameDay(row.recordDate, _date));
  }

  Widget _buildEntry(FamilyRecordIndex row, bool busy) => ListTile(
    key: ValueKey(row.id),
    leading: const Icon(Icons.description_outlined),
    title: Text(familyTemplatesById[row.templateId]!.title),
    subtitle: Text(
      '${familyEventLabel(row.recordDate, row.recordMinute)}${row.dateUncertain ? ' · 實際日期不確定' : ''}',
    ),
    trailing: const Icon(Icons.lock_outline, size: 18),
    onTap: busy ? null : () => _open(row, edit: false),
  );

  Widget _buildDetail(FamilyRecord record, FamilyRecordIndex entry, bool busy) {
    final template = familyTemplatesById[record.templateId]!;
    final rows = <Object>[
      for (final group in template.groups)
        if (group.fields.any(
          (field) => record.values.containsKey(field.id),
        )) ...[
          group,
          ...group.fields.where((field) => record.values.containsKey(field.id)),
        ],
    ];
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(template.title, style: Theme.of(context).textTheme.titleLarge),
        Text(
          '事件日期與時間：${familyEventLabel(record.recordDate, record.recordMinute)}${record.dateUncertain ? '（實際日期不確定）' : ''}',
        ),
        Text('建立時間：${_stamp(record.createdAt)}'),
        Text('更新時間：${_stamp(record.updatedAt)}'),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: busy || _controller.cleanupPending
                  ? null
                  : () => _open(entry, edit: true),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('編輯'),
            ),
            TextButton.icon(
              onPressed: busy || _controller.cleanupPending
                  ? null
                  : () => _delete(entry),
              icon: const Icon(Icons.delete_outline),
              label: const Text('刪除'),
            ),
            TextButton.icon(
              onPressed: busy ? null : () => _export(entry: entry),
              icon: const Icon(Icons.download),
              label: const Text('匯出這筆'),
            ),
          ],
        ),
      ],
    );
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return header;
        return switch (rows[index - 1]) {
          final FamilyFieldGroup group => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              Text(group.title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          final FamilyField field => ListTile(
            key: ValueKey(field.id),
            title: Text(field.label),
            subtitle: SelectableText(
              field.kind == FamilyFieldKind.check
                  ? '已勾選'
                  : record.values[field.id]!,
            ),
          ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }

  String _stamp(DateTime value) =>
      value.toLocal().toIso8601String().replaceFirst('T', ' ').split('.').first;
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.title,
    required this.create,
    required this.allowEmpty,
    this.onHelp,
  });
  final String title;
  final bool create, allowEmpty;
  final VoidCallback? onHelp;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _showConfirmation = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _password.text);
  }

  Widget _visibilityToggle({
    required bool visible,
    required String label,
    required VoidCallback onPressed,
  }) => IconButton(
    tooltip: visible ? '隱藏$label' : '顯示$label',
    onPressed: onPressed,
    icon: Icon(
      visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
    ),
  );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.create) const Text('至少 12 字元，請勿使用登入密碼或離線 PIN。忘記後無法找回。'),
          TextFormField(
            controller: _password,
            autofocus: true,
            obscureText: !_showPassword,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: '文件密碼',
              suffixIcon: _visibilityToggle(
                visible: _showPassword,
                label: '文件密碼',
                onPressed: () => setState(() => _showPassword = !_showPassword),
              ),
            ),
            onFieldSubmitted: widget.create ? null : (_) => _submit(),
            validator: (value) {
              final length = value?.runes.length ?? 0;
              if (length == 0) return widget.allowEmpty ? null : '請輸入文件密碼';
              if (length > 256 || (widget.create && length < 12)) {
                return '請使用 12 至 256 字元';
              }
              return null;
            },
          ),
          if (widget.create)
            TextFormField(
              controller: _confirm,
              obscureText: !_showConfirmation,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                labelText: '再次輸入文件密碼',
                suffixIcon: _visibilityToggle(
                  visible: _showConfirmation,
                  label: '確認密碼',
                  onPressed: () =>
                      setState(() => _showConfirmation = !_showConfirmation),
                ),
              ),
              validator: (value) => value == _password.text ? null : '兩次輸入不同',
              onFieldSubmitted: (_) => _submit(),
            ),
        ],
      ),
    ),
    actions: [
      if (widget.onHelp != null)
        TextButton(onPressed: widget.onHelp, child: const Text('忘記文件密碼？')),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('取消'),
      ),
      FilledButton(onPressed: _submit, child: const Text('確認')),
    ],
  );
}
