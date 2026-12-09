import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/service/export/controller_file_export.dart';

class DeviceDataActions extends StatelessWidget {
  const DeviceDataActions({
    super.key,
    required this.exportState,
    required this.onExport,
    required this.cleanup,
  });

  final ControllerFileExport exportState;
  final VoidCallback? onExport;
  final Widget cleanup;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: exportState,
          builder: (_, _) => OutlinedButton.icon(
            onPressed: exportState.running ? null : onExport,
            icon: exportState.running
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
            label: Text('${loc.exportExcel} · ${loc.dataStorageLocal}'),
          ),
        ),
        cleanup,
      ],
    );
  }
}
