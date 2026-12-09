import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/export/repository_local_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/service_personal_data.dart';

class ControllerOfflineExport extends ControllerFileExport {
  ControllerOfflineExport(this.access, this.profile);

  final ControllerOfflineAccess access;
  final OfflineProfile profile;

  Future<void> _confirmAccess() => access.confirmActive(profile);

  Future<List<Map<String, dynamic>>> _readRows({required bool memoriesOnly}) =>
      RepositoryLocalPersonalExportRows(access.profiles.store).read(
        owner: profile.account,
        resources:
            (memoriesOnly
                    ? const [TableNames.memoryTrace]
                    : RepositoryPersonalExportRows.tables)
                .where(profile.allowsResource),
        confirmAccess: _confirmAccess,
        requireResource: profile.requireResource,
      );

  Future<FileExportResult> export({
    required ServiceExportPlatform exporter,
    required AppLocalizations loc,
    bool memoriesOnly = false,
  }) => run(() async {
    final rows = await _readRows(memoriesOnly: memoriesOnly);
    if (memoriesOnly && rows.isEmpty) return null;
    return ServicePersonalData().exportDevice(
      email: profile.account,
      rows: rows,
      confirmAccess: _confirmAccess,
      exporter: exporter,
      loc: loc,
      memoriesOnly: memoriesOnly,
    );
  });
}
