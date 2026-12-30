import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';

/// Shared arrangement only; account and storage-specific actions are inputs.
class WidgetsLedgerDetailHeader extends StatelessWidget {
  const WidgetsLedgerDetailHeader({
    super.key,
    this.usage,
    this.summary,
    this.linkedSource,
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
  final ({ModelLinkedEntryDraft event, String accountName})? linkedSource;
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
        if (linkedSource case final source?)
          _LedgerLinkedSourceCard(
            event: source.event,
            accountName: source.accountName,
            filtered: filtered,
          ),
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

class _LedgerLinkedSourceCard extends StatelessWidget {
  const _LedgerLinkedSourceCard({
    required this.event,
    required this.accountName,
    required this.filtered,
  });

  final ModelLinkedEntryDraft event;
  final String accountName;
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final memory = event.kind == LinkedLedgerSourceKind.memory;
    final tone = memory
        ? DashboardNotebookTone.clay
        : DashboardNotebookTone.sage;
    final sourceLabel = memory ? loc.eventMemory : loc.ledgerSourceSchedule;
    final name = event.name.trim();
    final date = event.date;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: notebookPaper(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: NotebookChrome.of(context).line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tone.paperTint(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          memory
                              ? Icons.auto_stories_outlined
                              : Icons.event_outlined,
                          size: 16,
                          color: tone.accent(context),
                        ),
                      ),
                      Text(
                        sourceLabel,
                        style: TextStyle(color: tone.accent(context)),
                      ),
                    ],
                  ),
                ),
                if (name.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(name, style: theme.textTheme.titleMedium),
                ],
                const SizedBox(height: 4),
                Text(
                  date == null
                      ? loc.ledgerUndated
                      : DateFormat.yMMMd(loc.localeName).format(date),
                ),
                if (accountName.trim().isNotEmpty)
                  Text('${loc.accountName} · $accountName'),
                const SizedBox(height: 6),
                Text(
                  filtered
                      ? loc.ledgerAccountFilteredEntries
                      : loc.ledgerAllAccountEntries,
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      ),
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
