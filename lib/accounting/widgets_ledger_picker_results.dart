import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/controller_ledger_picker_paging.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';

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
  });

  final ControllerLedgerPickerPaging<T, C> controller;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final Widget Function(T) buildRow;
  final Widget? leading;
  final ScrollController? scrollController;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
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
  );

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
          return WidgetsLoadMore(
            owner: controller,
            scope: controller.revision,
            count: rows.length,
            hasMore: controller.hasMore,
            loading: controller.loading,
            error: controller.moreError,
            enabled: enabled,
            onLoadMore: controller.loadMore,
          );
        },
      );
    },
  );
}
