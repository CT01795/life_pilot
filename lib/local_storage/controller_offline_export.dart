import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/export/repository_local_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/model_personal_excel_scope.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/service_personal_data.dart';

class ControllerOfflineExport extends ControllerFileExport {
  ControllerOfflineExport(this.access, this.profile);

  final ControllerOfflineAccess access;
  final OfflineProfile profile;

  PersonalExcelScope get deviceExcelScope => PersonalExcelScope(
    DataStorageLocation.local,
    RepositoryPersonalExportRows.tables.where(profile.allowsResource),
  );

  Future<void> _confirmAccess() => access.confirmActive(profile);

  Future<List<Map<String, dynamic>>> _readRows({required bool memoriesOnly}) =>
      RepositoryLocalPersonalExportRows(access.profiles.store).read(
        owner: profile.account,
        resources: memoriesOnly
            ? const [TableNames.memoryTrace].where(profile.allowsResource)
            : deviceExcelScope.resources,
        fields: memoriesOnly
            ? const [
                ...RepositoryPersonalExportRows.fields,
                EventFields.unit,
                EventFields.masterUrl,
                EventFields.ageMin,
                EventFields.ageMax,
                EventFields.isFree,
                EventFields.priceMin,
                EventFields.priceMax,
                EventFields.isOutdoor,
              ]
            : RepositoryPersonalExportRows.fields,
        confirmAccess: _confirmAccess,
        requireResource: profile.requireResource,
      );

  Future<FileExportResult> export({
    required ServiceExportPlatform exporter,
    required AppLocalizations loc,
    bool memoriesOnly = false,
  }) => run(() async {
    final rows = await _readRows(memoriesOnly: memoriesOnly);
    if (rows.isEmpty) return null;
    if (memoriesOnly) {
      final events = [
        for (final row in rows)
          EventItem.fromJson(json: row['record'] as Map<String, dynamic>),
      ];
      final bytes = ServiceExportExcel().buildExcelBytes(events, loc);
      final stamp = DateTime.now().toIso8601String().split('T').first;
      await _confirmAccess();
      profile.requireResource(TableNames.memoryTrace);
      return exporter.exportFile(
        'life_pilot_device_memories_$stamp.xlsx',
        bytes,
      );
    }
    return ServicePersonalData().exportDevice(
      email: profile.account,
      rows: rows,
      confirmAccess: _confirmAccess,
      exporter: exporter,
      loc: loc,
    );
  });
}
