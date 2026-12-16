import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> confirmMemoryExportScope(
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
