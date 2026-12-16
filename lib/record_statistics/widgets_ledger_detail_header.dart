import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';

/// Shared arrangement only; account and storage-specific actions are inputs.
class WidgetsLedgerDetailHeader extends StatelessWidget {
  const WidgetsLedgerDetailHeader({
    super.key,
    this.usage,
    this.summary,
    required this.datePicker,
    required this.onManualEntry,
    this.voiceAction,
    required this.filters,
    required this.loading,
    required this.failed,
    required this.empty,
    required this.onRetry,
  });

  final Widget? usage, summary, voiceAction;
  final Widget datePicker, filters;
  final VoidCallback? onManualEntry;
  final VoidCallback onRetry;
  final bool loading, failed, empty;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      children: [
        const SizedBox(height: 8),
        ?usage,
        if (summary case final card?)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: card,
              ),
            ),
          ),
        datePicker,
        WidgetsLedgerManualEntryButton(onPressed: onManualEntry),
        ?voiceAction,
        filters,
        WidgetsLedgerResultStatus(
          loading: loading,
          failed: failed,
          empty: empty,
          retryLabel: loc.retry,
          emptyLabel: loc.noData,
          onRetry: onRetry,
        ),
        const Divider(),
      ],
    );
  }
}
