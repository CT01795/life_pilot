import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/model_personal_excel_scope.dart';
import 'package:life_pilot/utils/service/export/repository_local_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/repository_personal_export_rows.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/service_personal_data.dart';

class ControllerPersonalExport extends ControllerFileExport {
  ControllerPersonalExport({LocalDataStore? store})
    : _store = store ?? LocalDataStore.instance;

  final LocalDataStore _store;

  PersonalExcelScope get deviceExcelScope => PersonalExcelScope(
    DataStorageLocation.local,
    RepositoryPersonalExportRows.tables,
  );

  static ModelPersonalDataScope scopeOf(ControllerAuth auth) =>
      ModelPersonalDataScope(
        account: auth.currentAccount,
        storage: auth.preferredStorage,
        revision: auth.personalDataRevision,
      );

  static bool canExport(ControllerAuth auth, ModelPersonalDataScope scope) =>
      !auth.notifierDisposed &&
      auth.isLoggedIn &&
      !auth.isAnonymous &&
      !auth.accountVerificationBlocked &&
      scope.account.isNotEmpty &&
      scope.storage != null &&
      scopeOf(auth) == scope;

  Future<FileExportResult> export({
    required ControllerAuth auth,
    required ModelPersonalDataScope scope,
    required ServiceExportPlatform exporter,
    required AppLocalizations loc,
    bool skipEmptyDeviceFile = false,
  }) => run(() async {
    void assertCurrent() {
      if (notifierDisposed || !canExport(auth, scope)) {
        throw StateError('Export account or storage changed');
      }
    }

    assertCurrent();
    final service = ServicePersonalData();
    if (scope.storage == DataStorageLocation.cloud) {
      return service.export(
        email: scope.account,
        exporter: exporter,
        loc: loc,
        confirmAccess: () async => assertCurrent(),
      );
    }

    final rows = await RepositoryLocalPersonalExportRows(_store).read(
      owner: scope.account,
      resources: deviceExcelScope.resources,
      confirmAccess: () async => assertCurrent(),
    );
    if (skipEmptyDeviceFile && rows.isEmpty) return null;
    return service.exportDevice(
      email: scope.account,
      rows: rows,
      confirmAccess: () async => assertCurrent(),
      exporter: exporter,
      loc: loc,
    );
  });
}
