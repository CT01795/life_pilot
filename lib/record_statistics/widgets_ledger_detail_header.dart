import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';

/// Shared arrangement only; account and storage-specific actions are inputs.
class WidgetsLedgerDetailHeader extends StatelessWidget {
  const WidgetsLedgerDetailHeader({
    super.key,
    this.usage,
    this.summary,
    required this.periodSummary,
    required this.datePicker,
    required this.onManualEntry,
    this.openingManualEntry = false,
    this.voiceAction,
    required this.filters,
    required this.loading,
    required this.failed,
    required this.empty,
    this.filtered = false,
    required this.onRetry,
  });

  final Widget? usage, summary, voiceAction;
  final Widget datePicker, filters, periodSummary;
  final VoidCallback? onManualEntry;
  final bool openingManualEntry;
  final VoidCallback onRetry;
  final bool loading, failed, empty, filtered;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      children: [
        const SizedBox(height: 8),
        periodSummary,
        datePicker,
        _LedgerManualEntryButton(
          onPressed: onManualEntry,
          opening: openingManualEntry,
        ),
        ?voiceAction,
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
        filters,
        WidgetsLedgerResultStatus(
          loading: loading,
          failed: failed,
          empty: empty,
          retryLabel: loc.retry,
          emptyLabel: filtered
              ? loc.ledgerNoFilterMatches
              : loc.ledgerNoRecords,
          onRetry: onRetry,
        ),
        const Divider(),
      ],
    );
  }
}

class _LedgerManualEntryButton extends StatelessWidget {
  const _LedgerManualEntryButton({
    required this.onPressed,
    required this.opening,
  });

  final VoidCallback? onPressed;
  final bool opening;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.tonalIcon(
        onPressed: opening ? null : onPressed,
        icon: opening
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.edit_outlined),
        label: Text(AppLocalizations.of(context)!.manualEntry),
      ),
    ),
  );
}
