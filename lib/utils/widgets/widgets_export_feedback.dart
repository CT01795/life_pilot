import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';

String fileExportMessage(AppLocalizations loc, FileExportResult result) =>
    switch (result.status) {
      FileExportStatus.busy => loc.exportInProgress,
      FileExportStatus.empty => loc.noEventsToExport,
      FileExportStatus.failed => loc.exportFailed,
      FileExportStatus.success =>
        result.path == null || result.path!.isEmpty
            ? loc.exportSuccess
            : '${loc.exportSuccess}: ${result.path}',
    };
