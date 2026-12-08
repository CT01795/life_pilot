import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';

class ControllerFileExport extends SafeChangeNotifier {
  bool _running = false;
  bool get running => _running;

  /// The writer returns null when there is nothing to export.
  Future<FileExportResult> run(Future<String?> Function() writer) async {
    if (notifierDisposed) return (status: FileExportStatus.failed, path: null);
    if (_running) return (status: FileExportStatus.busy, path: null);
    _running = true;
    notifyListeners();
    try {
      final path = await writer();
      return (
        status: path == null
            ? FileExportStatus.empty
            : FileExportStatus.success,
        path: path,
      );
    } catch (error, stackTrace) {
      logger.e('File export failed', error: error, stackTrace: stackTrace);
      return (status: FileExportStatus.failed, path: null);
    } finally {
      _running = false;
      if (!notifierDisposed) notifyListeners();
    }
  }
}
