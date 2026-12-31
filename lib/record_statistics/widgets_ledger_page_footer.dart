import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsLedgerPageFooter extends StatefulWidget {
  const WidgetsLedgerPageFooter({
    super.key,
    required this.state,
    required this.onLoadMore,
  });

  final LedgerAccountFooter state;
  final VoidCallback? onLoadMore;

  @override
  State<WidgetsLedgerPageFooter> createState() =>
      _WidgetsLedgerPageFooterState();
}

class _WidgetsLedgerPageFooterState extends State<WidgetsLedgerPageFooter> {
  bool _pressedThisFrame = false;

  void _requestNextPage() {
    if (_pressedThisFrame ||
        (widget.state != LedgerAccountFooter.more &&
            widget.state != LedgerAccountFooter.retry)) {
      return;
    }
    // Prevent a second tap on the old button before the controller's loading
    // state is painted. The controller owns the request and its lifetime.
    _pressedThisFrame = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _pressedThisFrame = false,
    );
    widget.onLoadMore?.call();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state == LedgerAccountFooter.hidden) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final loading = state == LedgerAccountFooter.loading;
    final retry = state == LedgerAccountFooter.retry;
    final exhausted = state == LedgerAccountFooter.exhausted;
    final ink = retry
        ? DashboardNotebookTone.honey.accent(context)
        : chrome.ink;
    final paper = retry
        ? DashboardNotebookTone.honey.paperTint(context)
        : notebookPaper(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Center(
        // Keep the end marker in the same footprint so an append with only
        // a short final row cannot move the user back up the list.
        child: IndexedStack(
          alignment: Alignment.center,
          index: exhausted ? 0 : 1,
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(Icons.check_rounded, size: 16, color: chrome.mutedInk),
                Text(
                  loc.noMoreData,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: chrome.mutedInk),
                ),
              ],
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Semantics(
                liveRegion: loading || retry,
                child: OutlinedButton(
                  onPressed: loading || exhausted || widget.onLoadMore == null
                      ? null
                      : _requestNextPage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    disabledForegroundColor: chrome.mutedInk,
                    backgroundColor: paper,
                    disabledBackgroundColor: paper,
                    side: BorderSide(color: retry ? ink : chrome.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 20,
                          child: loading
                              ? CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: chrome.mutedInk,
                                  semanticsLabel: loc.loading,
                                )
                              : Icon(
                                  retry ? Icons.refresh : Icons.expand_more,
                                  size: 20,
                                ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          // Reserve the same height during a request and on
                          // failure, including when translated text wraps.
                          child: IndexedStack(
                            index: retry ? 1 : 0,
                            alignment: Alignment.center,
                            children: [
                              Text(
                                loc.ledgerLoadMore,
                                textAlign: TextAlign.center,
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    loc.ledgerNextPageFailed,
                                    textAlign: TextAlign.center,
                                  ),
                                  Text(
                                    loc.retry,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
