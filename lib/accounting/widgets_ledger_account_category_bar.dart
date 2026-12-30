import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class WidgetsLedgerAccountCategoryBar extends StatefulWidget {
  const WidgetsLedgerAccountCategoryBar({
    required this.category,
    this.points = false,
    required this.onChanged,
    super.key,
  });
  final AccountCategory category;
  final bool points;
  final ValueChanged<AccountCategory> onChanged;

  @override
  State<WidgetsLedgerAccountCategoryBar> createState() =>
      _WidgetsLedgerAccountCategoryBarState();
}

class _WidgetsLedgerAccountCategoryBarState
    extends State<WidgetsLedgerAccountCategoryBar>
    with SingleTickerProviderStateMixin {
  static const _categories = ModelLedgerAccountCategory.visible;
  int get _index =>
      _categories.indexOf(widget.category).clamp(0, _categories.length - 1);
  late final _tabs = TabController(
    length: _categories.length,
    initialIndex: _index,
    vsync: this,
  );

  @override
  void didUpdateWidget(covariant WidgetsLedgerAccountCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.category != oldWidget.category) _tabs.index = _index;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chrome.surface,
        border: Border(top: BorderSide(color: chrome.line)),
      ),
      child: SafeArea(
        top: false,
        child: TabBar(
          controller: _tabs,
          labelColor: chrome.selectedInk,
          unselectedLabelColor: chrome.mutedInk,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 4,
          ),
          indicator: BoxDecoration(
            color: chrome.selected,
            border: Border.all(
              color: chrome.selectedInk.withValues(alpha: .45),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          dividerColor: Colors.transparent,
          onTap: (index) {
            final category = _categories[index];
            if (category != widget.category) widget.onChanged(category);
          },
          tabs: [
            Tab(text: loc.accountPersonal),
            Tab(text: widget.points ? loc.pointGroup : loc.accountProject),
          ],
        ),
      ),
    );
  }
}
