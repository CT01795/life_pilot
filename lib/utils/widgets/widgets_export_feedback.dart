import 'package:flutter/material.dart';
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

/// Let the export finish independently of the view that opened it.
Future<void> runExportWithRouteFeedback(
  BuildContext source, {
  required bool Function() isCurrent,
  required Future<FileExportResult> Function() export,
}) async {
  if (!source.mounted || !isCurrent()) return;
  final route = ModalRoute.of(source);
  final loc = AppLocalizations.of(source)!;
  final result = await export();
  if (!source.mounted || !isCurrent() || route?.isCurrent == false) return;
  ScaffoldMessenger.maybeOf(
    source,
  )?.showSnackBar(SnackBar(content: Text(fileExportMessage(loc, result))));
}
