import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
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
  await runWithSourceRouteScope(context, scope, (scope) async {
    final confirmed = await showProtectedDialog<bool>(
      context: context,
      scope: scope,
      builder: (_) => _MemoryExportConfirmation(storage: storage),
    );
    bool canShowResult() =>
        context.mounted && scope.isCurrent() && source?.isCurrent != false;
    if (confirmed != true || !canShowResult()) return;
    final result = await export();
    if (!canShowResult()) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          result.status == FileExportStatus.empty
              ? loc.memoryExportEmpty
              : fileExportMessage(loc, result),
        ),
      ),
    );
  });
}

class _MemoryExportConfirmation extends StatelessWidget {
  const _MemoryExportConfirmation({required this.storage});

  final DataStorageLocation storage;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final sage = DashboardNotebookTone.sage.accent(context);
    final local = storage == DataStorageLocation.local;
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      scrollable: true,
      icon: Icon(Icons.file_download_outlined, color: sage),
      title: Text(loc.exportExcel),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: sage.withValues(alpha: .10),
                border: Border.all(color: sage.withValues(alpha: .26)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        local ? Icons.devices_outlined : Icons.cloud_outlined,
                        color: sage,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          local ? loc.dataStorageLocal : loc.dataStorageCloud,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    local
                        ? loc.memoryExportDeviceScope
                        : loc.memoryExportCloudScope,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(loc.memoryExportFiltersIgnored),
            const SizedBox(height: 6),
            Text(loc.memoryExportNotBackup, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(loc.exportExcel),
        ),
      ],
    );
  }
}
