import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/controller_ledger_picker_paging.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsLedgerPickerResults<T, C extends Object> extends StatelessWidget {
  const WidgetsLedgerPickerResults({
    super.key,
    required this.controller,
    required this.searchController,
    required this.onSearchChanged,
    required this.buildRow,
    this.leading,
    this.scrollController,
    this.enabled = true,
    this.notebookHeader,
    this.searching,
  });

  final ControllerLedgerPickerPaging<T, C> controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final Widget Function(T) buildRow;
  final Widget? leading;
  final ScrollController? scrollController;
  final bool enabled;
  final Widget? notebookHeader;
  final bool Function()? searching;

  @override
  Widget build(BuildContext context) => notebookHeader == null
      ? Column(
          children: [
            TextField(
              controller: searchController,
              enabled: enabled,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: AppLocalizations.of(context)!.search,
              ),
              onChanged: onSearchChanged,
            ),
            const SizedBox(height: 8),
            Expanded(child: _results()),
          ],
        )
      : _notebookResults();

  // The linked picker uses one scroll surface so search, the category labels,
  // and the result states stay reachable with the keyboard open.
  Widget _notebookResults() => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final loc = AppLocalizations.of(context)!;
      final rows = controller.rows;
      return CustomScrollView(
        controller: scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: notebookHeader),
          SliverToBoxAdapter(
            child: WidgetsAccountSearchField(
              controller: searchController,
              hintText: loc.search,
              enabled: enabled,
              onChanged: onSearchChanged,
              onClear: () => onSearchChanged(''),
            ),
          ),
          if (rows.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: _notebookFirstState(context)),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              sliver: SliverList.builder(
                itemCount: rows.length + 1,
                itemBuilder: (context, index) => index < rows.length
                    ? buildRow(rows[index])
                    : _footer(rows.length, explainError: true, loc: loc),
              ),
            ),
        ],
      );
    },
  );

  Widget _notebookFirstState(BuildContext context) {
    if (controller.loading) return const CircularProgressIndicator();
    final loc = AppLocalizations.of(context)!;
    final failed = controller.firstError != null;
    final filtered = searching?.call() ?? false;
    final accent =
        (failed ? DashboardNotebookTone.clay : DashboardNotebookTone.honey)
            .accent(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            failed
                ? Icons.error_outline
                : filtered
                ? Icons.search_off
                : Icons.inbox_outlined,
            color: accent,
          ),
          const SizedBox(height: 8),
          Text(
            failed
                ? loc.accountListLoadFailed
                : filtered
                ? loc.ledgerAccountSearchEmpty
                : loc.ledgerAccountOverviewEmpty,
            textAlign: TextAlign.center,
          ),
          if (failed)
            TextButton(
              onPressed: enabled ? controller.retryFirst : null,
              child: Text(loc.retry),
            ),
        ],
      ),
    );
  }

  Widget _results() => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final loc = AppLocalizations.of(context)!;
      final rows = controller.rows;
      if (rows.isEmpty) {
        return Column(
          children: [
            ?leading,
            Expanded(
              child: Center(
                child: controller.loading
                    ? const CircularProgressIndicator()
                    : controller.firstError != null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(loc.accountListLoadFailed),
                          TextButton(
                            onPressed: enabled ? controller.retryFirst : null,
                            child: Text(loc.retry),
                          ),
                        ],
                      )
                    : Text(loc.accountListEmpty),
              ),
            ),
          ],
        );
      }
      final leadingCount = leading == null ? 0 : 1;
      return ListView.builder(
        controller: scrollController,
        itemCount: rows.length + leadingCount + 1,
        itemBuilder: (_, index) {
          if (index == 0 && leading != null) return leading!;
          final rowIndex = index - leadingCount;
          if (rowIndex < rows.length) return buildRow(rows[rowIndex]);
          return _footer(rows.length, loc: loc);
        },
      );
    },
  );

  Widget _footer(
    int count, {
    required AppLocalizations loc,
    bool explainError = false,
  }) {
    final more = WidgetsLoadMore(
      owner: controller,
      scope: controller.revision,
      count: count,
      hasMore: controller.hasMore,
      loading: controller.loading,
      error: controller.moreError,
      enabled: enabled,
      onLoadMore: controller.loadMore,
    );
    if (!explainError || controller.moreError == null) return more;
    return Column(
      children: [
        Text(loc.accountListLoadFailed, textAlign: TextAlign.center),
        more,
      ],
    );
  }
}
