import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:file_picker/file_picker.dart';
import 'package:charset/charset.dart';
import 'package:excel/excel.dart';

class ControllerAppBarActions extends SafeChangeNotifier {
  final ControllerAuth auth;
  final ServiceEvent _serviceEvent;
  final ModelEvent _modelEvent;
  final ServiceExportPlatform _exportService;
  final ServiceExportExcel _excelService;
  final String _tableName;
  final Future<void> Function() _refreshAfterImport;

  ControllerAppBarActions({
    required this.auth,
    required this._serviceEvent,
    required this._modelEvent,
    required this._exportService,
    required this._excelService,
    required this._tableName,
    required this._refreshAfterImport,
  });

  bool _isExporting = false;

  bool _isUploading = false;

  Timer? _debounce;

  /// ✅ Debounce 用，減少頻繁通知（例如快速開關搜尋面板）
  void _notifyDebounced() {
    if (_disposed) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      if (!_disposed) notifyListeners();
    });
  }

  // ✅ 切換搜尋面板顯示/隱藏
  void toggleSearchPanel() {
    if (_disposed) return;
    _modelEvent.setSearchPanelVisible(!_modelEvent.showSearchPanel);
    _notifyDebounced();
  }

  // ✅ 使用Excel 上傳事件
  Future<String> uploadEvents(AppLocalizations loc) async {
    if (_isUploading) return loc.exportInProgress;
    final account = auth.currentAccount;
    final revision = auth.personalDataRevision;
    final storage = auth.preferredStorage;
    bool current() =>
        !_disposed &&
        account != null &&
        account.isNotEmpty &&
        auth.currentAccount == account &&
        auth.personalDataRevision == revision &&
        auth.preferredStorage == storage;
    if (!current() || account == null) return loc.uploadFailed;
    _setState(uploading: true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return loc.uploadFailed;
      final file = result.files.first;
      var bytes = result.files.first.bytes;
      // 如果 bytes 為 null，嘗試用 path 讀
      if ((bytes == null || bytes.isEmpty) && result.files.first.path != null) {
        bytes = await File(result.files.first.path!).readAsBytes();
      }

      // bytes 還是 null 才回傳失敗
      if (bytes == null || bytes.isEmpty) return loc.uploadFailed;

      final filename = file.name.toLowerCase();
      List<EventItem> events = [];
      final sourceIds = <String>{};
      if (filename.endsWith('.csv')) {
        String csv;
        try {
          csv = utf8.decode(bytes);
        } catch (e, s) {
          logger.e('❌ utf8 decode error: $e', stackTrace: s);
          csv = Charset.getByName('big5')!.decode(bytes);
        }
        events = _excelService.parseCsv(csv, loc, sourceIds: sourceIds);
      } else if (filename.endsWith('.xlsx')) {
        final excel = Excel.decodeBytes(bytes);
        if (excel.tables.isEmpty) return loc.noEventsToUpload;
        final sheet = excel.tables.values.first;
        events = _excelService.parseExcel(sheet, loc, sourceIds: sourceIds);
      }

      if (events.isEmpty) {
        return loc.noEventsToUpload;
      }

      await _serviceEvent.importEvents(
        account: account,
        tableName: _tableName,
        storage: storage,
        rows: events,
        sourceIds: sourceIds,
        isCurrent: current,
      );
      if (!current()) return loc.uploadFailed;
      await _refreshAfterImport();
      return loc.uploadSuccess;
    } catch (e, s) {
      logger.e('❌ uploadEventsFromExcel error: $e', stackTrace: s);
      return '${loc.uploadFailed}: $e';
    } finally {
      _setState(uploading: false);
    }
  }

  // ✅ 匯出事件為 Excel
  Future<String> exportEvents(AppLocalizations loc) async {
    if (_isExporting) return loc.exportInProgress;
    _setState(exporting: true);
    try {
      final account = auth.currentAccount;
      final revision = auth.personalDataRevision;
      final storage = auth.preferredStorage;
      final events = await _serviceEvent.loadExcelExport(
        tableName: _tableName,
        account: account,
        storage: storage,
      );
      if (_disposed ||
          auth.currentAccount != account ||
          auth.personalDataRevision != revision ||
          auth.preferredStorage != storage) {
        return loc.exportFailed;
      }
      if (events.isEmpty) {
        return loc.noEventsToExport;
      }
      final bytes = _excelService.buildExcelBytes(events, loc);
      final filename = 'events_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final filePath = await _exportService.exportFile(filename, bytes);
      // 5️⃣ 根據結果回傳 enum 給 UI 層
      return '${loc.exportSuccess}: $filePath';
    } catch (e, s) {
      logger.e('❌ exportEvents error: $e', stackTrace: s);
      return '${loc.exportFailed}: $e';
    } finally {
      _setState(exporting: false);
    }
  }

  // --- 狀態管理 ---
  void _setState({bool? exporting, bool? uploading}) {
    if (_disposed) return;
    bool changed = false;

    if (exporting != null && exporting != _isExporting) {
      _isExporting = exporting;
      changed = true;
    }
    if (uploading != null && uploading != _isUploading) {
      _isUploading = uploading;
      changed = true;
    }

    if (changed) notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
