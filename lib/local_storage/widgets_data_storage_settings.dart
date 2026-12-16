import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_choice.dart';

/// Shared presentation; the signed-in and PIN routes supply their own actions.
class WidgetsDataStorageSettings extends StatelessWidget {
  const WidgetsDataStorageSettings({
    super.key,
    required this.choice,
    required this.actions,
    this.enrollment,
    this.transferring = false,
    this.titleInAppBar = false,
  });

  final DataStorageChoice choice;
  final Widget actions;
  final Widget? enrollment;
  final bool transferring;
  final bool titleInAppBar;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      if (!titleInAppBar) ...[
        Text(
          AppLocalizations.of(context)!.dataStorageTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
      ],
      choice,
      const SizedBox(height: 16),
      if (choice.deviceOnly) ...[
        Text(AppLocalizations.of(context)!.offlineReconnectHint),
        const SizedBox(height: 16),
      ],
      ?enrollment,
      actions,
      if (transferring) ...[
        const SizedBox(height: 16),
        const Center(child: CircularProgressIndicator()),
      ],
    ],
  );
}
