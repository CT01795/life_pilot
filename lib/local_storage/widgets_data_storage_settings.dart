import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_choice.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Shared presentation; the signed-in and PIN routes supply their own actions.
class WidgetsDataStorageSettings extends StatelessWidget {
  const WidgetsDataStorageSettings({
    super.key,
    required this.location,
    required this.cleanup,
    this.transferChoice,
    this.deviceExport,
    this.pinOffline = false,
    this.enrollment,
    this.transferring = false,
    this.header,
  });

  final DataStorageLocation location;
  final DataStorageChoice? transferChoice;
  final Widget cleanup;
  final Widget? enrollment, deviceExport;
  final bool transferring, pinOffline;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final onDevice = location == DataStorageLocation.local;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (header case final heading?) ...[
          Semantics(header: true, child: heading),
          const SizedBox(height: 12),
        ],
        _StorageSection(
          tone: DashboardNotebookTone.sage,
          icon: onDevice ? Icons.devices_outlined : Icons.cloud_outlined,
          title: loc.storageSettingsCurrentLocation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                onDevice ? loc.dataStorageLocal : loc.dataStorageCloud,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                onDevice
                    ? loc.dataStorageLocalWarning
                    : loc.dataStorageCloudWarning,
              ),
            ],
          ),
        ),
        _StorageSection(
          tone: DashboardNotebookTone.honey,
          icon: Icons.download_outlined,
          title: loc.accountMenuDataExport,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                deviceExport == null
                    ? loc.storageSettingsDeviceExportOnly
                    : loc.storageSettingsExportDescription,
              ),
              if (deviceExport case final widget?) ...[
                const SizedBox(height: 8),
                widget,
              ],
            ],
          ),
        ),
        _StorageSection(
          tone: DashboardNotebookTone.lilac,
          icon: Icons.swap_horiz,
          title: loc.storageSettingsTransfer,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (pinOffline)
                Text(loc.storageSettingsReconnectToTransfer)
              else ...[
                Text(loc.storageSettingsTransferDescription),
                if (transferChoice case final choice?) ...[
                  const SizedBox(height: 8),
                  choice,
                ],
                if (transferring) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(semanticsLabel: loc.loading),
                ],
              ],
            ],
          ),
        ),
        _StorageSection(
          tone: DashboardNotebookTone.clay,
          icon: Icons.cleaning_services_outlined,
          title: loc.dataCleanupTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Text(loc.storageSettingsCleanupDescription), cleanup],
          ),
        ),
        ?enrollment,
      ],
    );
  }
}

class _StorageSection extends StatelessWidget {
  const _StorageSection({
    required this.title,
    required this.icon,
    required this.tone,
    required this.child,
  });
  final String title;
  final IconData icon;
  final DashboardNotebookTone tone;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final accent = tone.accent(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: notebookPaper(context),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: .24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(child: Icon(icon, color: accent)),
                const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
