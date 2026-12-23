import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/accounting/controller_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/model_linked_ledger_picker_account.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/widgets_ledger_picker_results.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

Future<T?> showLinkedLedgerPicker<T>(
  BuildContext context, {
  required bool points,
  String? currency,
  required LinkedLedgerAccountReader<T> load,
  required Future<T> Function(LedgerAccountDraft) create,
  required String Function(T) idOf,
  required LinkedLedgerPickerAccount Function(T) detailsOf,
  required RouteViewScope scope,
}) => showProtectedDialog<T>(
  context: context,
  scope: scope,
  builder: (_) => _LinkedLedgerPicker<T>(
    points: points,
    currency: currency,
    load: load,
    create: create,
    idOf: idOf,
    detailsOf: detailsOf,
    scope: scope,
  ),
);

class _LinkedLedgerPicker<T> extends StatefulWidget {
  const _LinkedLedgerPicker({
    required this.points,
    required this.currency,
    required this.load,
    required this.create,
    required this.idOf,
    required this.detailsOf,
    required this.scope,
  });
  final bool points;
  final String? currency;
  final LinkedLedgerAccountReader<T> load;
  final Future<T> Function(LedgerAccountDraft) create;
  final String Function(T) idOf;
  final LinkedLedgerPickerAccount Function(T) detailsOf;
  final RouteViewScope scope;

  @override
  State<_LinkedLedgerPicker<T>> createState() => _LinkedLedgerPickerState<T>();
}

class _LinkedLedgerPickerState<T> extends State<_LinkedLedgerPicker<T>> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  bool _creating = false;
  late final ControllerLinkedLedgerPicker<T> _paging;

  @override
  void initState() {
    super.initState();
    _paging = ControllerLinkedLedgerPicker(
      isCurrent: () => mounted && widget.scope.isCurrent(),
      keyOf: widget.idOf,
      load: widget.load,
    );
    unawaited(_paging.retryFirst());
  }

  bool _current(int generation) =>
      mounted && generation == _paging.revision && widget.scope.isCurrent();

  Future<void> _create() async {
    if (_creating || !widget.scope.isCurrent()) return;
    final generation = _paging.revision;
    final category = _paging.category;
    setState(() => _creating = true);
    try {
      T? created;
      final saved = await showLedgerAccountCreator(
        context,
        scope: (
          changes: Listenable.merge([widget.scope.changes, _paging]),
          isCurrent: () => _current(generation),
        ),
        category: category,
        points: widget.points,
        currency: widget.currency,
        onSave: (draft) async => created = await widget.create(draft),
      );
      if (saved && created != null && _current(generation)) {
        Navigator.pop(context, created);
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  void dispose() {
    _paging.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final tone = widget.points
        ? DashboardNotebookTone.lilac
        : DashboardNotebookTone.sage;
    final accent = tone.accent(context);
    return Dialog(
      key: const ValueKey('linked-ledger-picker'),
      backgroundColor: notebookPaper(context),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      constraints: const BoxConstraints(maxWidth: 480),
      child: LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          width: 480,
          height: (MediaQuery.sizeOf(context).height * .72)
              .clamp(0, constraints.maxHeight)
              .toDouble(),
          child: Column(
            children: [
              Expanded(
                child: WidgetsLedgerPickerResults(
                  controller: _paging,
                  searchController: _search,
                  onSearchChanged: (value) {
                    if (_paging.search(value) && _scroll.hasClients) {
                      _scroll.jumpTo(0);
                    }
                  },
                  scrollController: _scroll,
                  enabled: !_creating,
                  searching: () => _paging.searching,
                  notebookHeader: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  widget.points
                                      ? Icons.stars_outlined
                                      : Icons.account_balance_wallet_outlined,
                                  color: accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  loc.selectAccount,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: loc.cancel,
                              onPressed: _creating
                                  ? null
                                  : () => Navigator.pop(context),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final category in [
                              AccountCategory.personal,
                              AccountCategory.project,
                            ])
                              ChoiceChip(
                                label: Text(
                                  _categoryLabel(loc, category, widget.points),
                                ),
                                selected: category == _paging.category,
                                onSelected: _creating
                                    ? null
                                    : (_) {
                                        if (!_paging.selectCategory(category)) {
                                          return;
                                        }
                                        if (_scroll.hasClients) {
                                          _scroll.jumpTo(0);
                                        }
                                        setState(() {});
                                      },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  buildRow: (row) => _LinkedLedgerAccountTile(
                    key: ValueKey(('linked-ledger-account', widget.idOf(row))),
                    account: widget.detailsOf(row),
                    points: widget.points,
                    accent: accent,
                    onTap: _creating
                        ? null
                        : () {
                            if (_paging.canSelect(row)) {
                              Navigator.pop(context, row);
                            }
                          },
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _creating ? null : _create,
                    icon: const Icon(Icons.add),
                    label: Text(loc.accountNew),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _categoryLabel(
  AppLocalizations loc,
  AccountCategory category,
  bool points,
) => switch (category) {
  AccountCategory.personal => loc.accountPersonal,
  AccountCategory.project => points ? loc.pointGroup : loc.accountProject,
  AccountCategory.master => loc.accountMaster,
};

class _LinkedLedgerAccountTile extends StatelessWidget {
  const _LinkedLedgerAccountTile({
    super.key,
    required this.account,
    required this.points,
    required this.accent,
    required this.onTap,
  });

  final LinkedLedgerPickerAccount account;
  final bool points;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final currency = account.currency?.trim() ?? '';
    final tags = [
      _categoryLabel(loc, account.category, points),
      if (!points && currency.isNotEmpty) currency,
      if (account.isShared) loc.ledgerSharedAccount,
    ];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 0,
      color: theme.colorScheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: .25)),
      ),
      child: ListTile(
        enabled: onTap != null,
        title: Text(account.name, style: theme.textTheme.titleMedium),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final text in tags)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      text,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
