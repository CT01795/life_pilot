import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';
import 'package:life_pilot/utils/service/export/model_file_export.dart';
import 'package:life_pilot/utils/service/export/model_personal_excel_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Settings supplies the authorized projection and export action.
Future<void> showDeviceDataExport(
  BuildContext source, {
  required RouteViewScope scope,
  required PersonalExcelScope selection,
  required ControllerFileExport controller,
  required Future<FileExportResult> Function() export,
}) async {
  if (controller.running || ModalRoute.of(source)?.isCurrent == false) return;
  await runWithSourceRouteScope(source, scope, (scope) async {
    await showProtectedDialog<void>(
      context: source,
      scope: scope,
      builder: (_) => _DeviceDataExportDialog(
        selection: selection,
        controller: controller,
        scope: scope,
        export: export,
      ),
    );
  });
}

class _DeviceDataExportDialog extends StatefulWidget {
  const _DeviceDataExportDialog({
    required this.selection,
    required this.controller,
    required this.scope,
    required this.export,
  });

  final PersonalExcelScope selection;
  final ControllerFileExport controller;
  final RouteViewScope scope;
  final Future<FileExportResult> Function() export;

  @override
  State<_DeviceDataExportDialog> createState() =>
      _DeviceDataExportDialogState();
}

class _DeviceDataExportDialogState extends State<_DeviceDataExportDialog> {
  FileExportResult? _result;
  bool _submitting = false;

  Future<void> _start() async {
    if (_submitting || widget.controller.running || !widget.scope.isCurrent()) {
      return;
    }
    final route = ModalRoute.of(context);
    setState(() {
      _submitting = true;
      _result = null;
    });
    final result = await widget.export();
    if (!mounted || !widget.scope.isCurrent() || route?.isActive == false) {
      return;
    }
    if (route?.isCurrent == false) {
      route!.navigator?.removeRoute(route);
      return;
    }
    setState(() {
      _submitting = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final local = widget.selection.storage == DataStorageLocation.local;
    final resources = widget.selection.resources;
    final modules = [
      if (resources.contains(TableNames.calendarEvents)) loc.dataExportCalendar,
      if (resources.contains(TableNames.memoryTrace)) loc.memoryTrace,
      if (resources.contains(TableNames.accountingAccount) ||
          resources.contains(TableNames.accountingDetail))
        loc.dataExportAccounting,
      if (resources.contains(TableNames.pointRecordAccount) ||
          resources.contains(TableNames.pointRecordDetail))
        loc.dataExportPoints,
    ];
    final status = _result?.status;
    final message = switch (status) {
      FileExportStatus.busy => loc.exportInProgress,
      FileExportStatus.empty => loc.storageExportEmpty,
      FileExportStatus.failed => loc.exportFailed,
      FileExportStatus.success => loc.exportSuccess,
      null => null,
    };
    final tone = status == FileExportStatus.failed
        ? DashboardNotebookTone.clay
        : DashboardNotebookTone.sage;
    final finished =
        status == FileExportStatus.success || status == FileExportStatus.empty;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final busy = _submitting || widget.controller.running;
        return AlertDialog(
          backgroundColor: notebookPaper(context),
          scrollable: true,
          icon: Icon(Icons.download_outlined, color: tone.accent(context)),
          title: Text(loc.accountMenuDataExport),
          content: SizedBox(
            width: 420,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: DashboardNotebookTone.honey.paperTint(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            local
                                ? Icons.devices_outlined
                                : Icons.cloud_outlined,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              local
                                  ? loc.dataStorageLocal
                                  : loc.dataStorageCloud,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(PersonalExcelScope.format),
                      const SizedBox(height: 8),
                      Text(
                        loc.storageExportScope,
                        style: theme.textTheme.labelLarge,
                      ),
                      for (final module in modules) Text('• $module'),
                      if (modules.isEmpty) Text(loc.storageExportEmpty),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(loc.memoryExportNotBackup),
                if (busy) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(loc.storageExportWorking),
                  ),
                  const SizedBox(height: 6),
                  const LinearProgressIndicator(),
                ] else if (message != null) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: tone.paperTint(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message,
                            style: TextStyle(color: tone.accent(context)),
                          ),
                          if (status == FileExportStatus.success &&
                              _result?.path?.isNotEmpty == true)
                            SelectableText(_result!.path!),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(busy || status != null ? loc.close : loc.cancel),
            ),
            if (!finished && modules.isNotEmpty)
              FilledButton(
                onPressed: busy ? null : _start,
                child: Text(
                  status == FileExportStatus.failed
                      ? loc.retry
                      : loc.exportExcel,
                ),
              ),
          ],
        );
      },
    );
  }
}
