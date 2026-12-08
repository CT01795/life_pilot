import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/service_personal_data.dart';

class ControllerOfflineExport extends ControllerFileExport {
  ControllerOfflineExport(this.records);

  final ControllerOfflineRecords records;

  Future<FileExportResult> export({
    required ServiceExportPlatform exporter,
    required AppLocalizations loc,
    bool memoriesOnly = false,
  }) => run(() async {
    final rows = memoriesOnly
        ? await records.readMemoryExport()
        : await records.readDeviceExport();
    if (memoriesOnly && rows.isEmpty) return null;
    return ServicePersonalData().exportDevice(
      email: records.profile.account,
      rows: rows,
      confirmAccess: () => records.access.confirmActive(records.profile),
      exporter: exporter,
      loc: loc,
      memoriesOnly: memoriesOnly,
    );
  });
}
