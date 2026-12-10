import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

/// Shared presentation; the signed-in and PIN routes supply their own actions.
class WidgetsDataStorageSettings extends StatelessWidget {
  const WidgetsDataStorageSettings({
    super.key,
    required this.choice,
    required this.actions,
    this.notice,
    this.enrollment,
    this.transferring = false,
    this.titleInAppBar = false,
  });

  final Widget choice;
  final Widget actions;
  final String? notice;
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
      if (notice case final message?) ...[
        Text(message),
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
