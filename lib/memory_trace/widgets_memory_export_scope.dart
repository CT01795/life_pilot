import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/widgets/widgets_export_feedback.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Both views confirm the scope before exporting and suppress stale feedback.
Future<void> runMemoryExport(
  BuildContext context, {
  required DataStorageLocation storage,
  required RouteViewScope scope,
  required Future<FileExportResult> Function() export,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  if (!current()) return;
  final loc = AppLocalizations.of(context)!;
  final source = ModalRoute.of(context);
  if (!await _confirmMemoryExportScope(
        context,
        storage: storage,
        scope: scope,
      ) ||
      !current()) {
    return;
  }
  final result = await export();
  if (current() && context.mounted && source?.isCurrent != false) {
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(fileExportMessage(loc, result))));
  }
}

Future<bool> _confirmMemoryExportScope(
  BuildContext context, {
  required DataStorageLocation storage,
  required RouteViewScope scope,
}) async {
  final loc = AppLocalizations.of(context)!;
  final confirmed = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (dialog) => AlertDialog(
      title: Text(loc.exportExcel),
      content: Text(
        storage == DataStorageLocation.local
            ? loc.memoryExportDeviceScope
            : loc.memoryExportCloudScope,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(loc.exportExcel),
        ),
      ],
    ),
  );
  return confirmed == true && context.mounted && scope.isCurrent();
}
