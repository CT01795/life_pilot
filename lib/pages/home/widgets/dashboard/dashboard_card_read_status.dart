import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Read feedback stays inside its card and never initiates a page refresh.
class DashboardCardReadStatus extends StatefulWidget {
  const DashboardCardReadStatus({
    super.key,
    required this.loading,
    required this.failed,
    required this.hasSnapshot,
    this.onRetry,
    this.sectionLabel,
  });

  final bool loading, failed, hasSnapshot;
  final Future<void> Function()? onRetry;
  final String? sectionLabel;

  @override
  State<DashboardCardReadStatus> createState() =>
      _DashboardCardReadStatusState();
}

class _DashboardCardReadStatusState extends State<DashboardCardReadStatus> {
  bool _retrying = false;

  Future<void> _retry() async {
    final retry = widget.onRetry;
    if (_retrying || widget.loading || !widget.failed || retry == null) return;
    setState(() => _retrying = true);
    try {
      await retry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.loading || _retrying;
    if (!busy && !widget.failed) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final tone = busy ? DashboardNotebookTone.sage : DashboardNotebookTone.clay;
    final ink = tone.accent(context);
    final message = busy
        ? (widget.hasSnapshot ? loc.dashboardUpdatingCard : loc.loading)
        : (widget.hasSnapshot
              ? loc.dashboardShowingPrevious
              : loc.dashboardLoadFailed);
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: tone.paperTint(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            if (busy)
              SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: ink),
              )
            else
              Icon(Icons.info_outline, size: 18, color: ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                [?widget.sectionLabel, message].join(' · '),
                style: TextStyle(color: ink),
              ),
            ),
            if (!busy && widget.onRetry != null)
              TextButton(onPressed: _retry, child: Text(loc.retry)),
          ],
        ),
      ),
    );
  }
}
