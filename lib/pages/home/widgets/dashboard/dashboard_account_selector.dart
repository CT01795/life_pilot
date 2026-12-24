import 'dart:async';

import 'package:life_pilot/accounting/controller_ledger_picker_paging.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/widgets_ledger_picker_results.dart';
import 'package:life_pilot/accounting/widgets_ledger_picker_account_tile.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

class DashboardAccountOption {
  const DashboardAccountOption({
    required this.id,
    required this.name,
    required this.category,
    this.sharedKind,
  });

  final String id;
  final String name;
  final String category;
  final LedgerKind? sharedKind;
}

class DashboardAccountOptionPage {
  const DashboardAccountOptionPage({
    required this.rows,
    required this.nextCursor,
  });

  final List<DashboardAccountOption> rows;
  final Map<String, dynamic>? nextCursor;
}

class _DashboardAccountSelection {
  const _DashboardAccountSelection.account(this.account)
    : shouldClear = false,
      shouldOpenAccounts = false;

  const _DashboardAccountSelection.clear()
    : account = null,
      shouldClear = true,
      shouldOpenAccounts = false;

  const _DashboardAccountSelection.openAccounts()
    : account = null,
      shouldClear = false,
      shouldOpenAccounts = true;

  final DashboardAccountOption? account;
  final bool shouldClear;
  final bool shouldOpenAccounts;
}

typedef DashboardAccountLoader =
    Future<DashboardAccountOptionPage> Function({
      required String search,
      Map<String, dynamic>? cursor,
      String? selectedId,
    });

/// Shared account picker used by the accounting and point dashboard cards.
///
/// Keeping loading, empty-state, clear-selection and error handling here avoids
/// the two selectors drifting apart when their UI is changed.
class DashboardAccountSelector extends StatefulWidget {
  const DashboardAccountSelector({
    super.key,
    required this.icon,
    required this.selectedAccountId,
    required this.selectedAccountName,
    required this.loadAccounts,
    required this.onChanged,
    required this.onOpenAccountPage,
    required this.accountPageLabel,
    this.onSharedChanged,
    this.captureScope,
    this.selectedSharedKind,
    this.points = false,
  });

  final IconData icon;
  final String? selectedAccountId;
  final String? selectedAccountName;
  final LedgerKind? selectedSharedKind;
  final bool points;
  final DashboardAccountLoader loadAccounts;
  final Future<void> Function(DashboardAccountOption? account) onChanged;
  final VoidCallback onOpenAccountPage;
  final String accountPageLabel;
  final Future<void> Function(DashboardAccountOption)? onSharedChanged;
  final RouteViewScope Function()? captureScope;

  @override
  State<DashboardAccountSelector> createState() =>
      _DashboardAccountSelectorState();
}

class _DashboardAccountSelectorState extends State<DashboardAccountSelector> {
  bool _isLoading = false;
  Object? _request;
  VoidCallback? _stopListening;

  @override
  void dispose() {
    _stopListening?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Tooltip(
      message: loc.selectAccount,
      child: ActionChip(
        avatar: _isLoading
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(widget.icon),
        label: SizedBox(
          width: double.infinity,
          child: Text(
            widget.selectedAccountName ?? loc.selectAccount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.left,
          ),
        ),
        onPressed: _request != null ? null : () => _selectAccount(loc),
      ),
    );
  }

  Future<void> _selectAccount(AppLocalizations loc) async {
    if (_request != null) return;
    final action = widget;
    final scope = action.captureScope?.call();
    if (scope?.isCurrent() == false) return;
    final request = _request = Object();
    bool current() =>
        mounted && identical(_request, request) && scope?.isCurrent() != false;
    void finish() {
      if (!identical(_request, request)) return;
      _stopListening?.call();
      _stopListening = null;
      _request = null;
      if (mounted) setState(() => _isLoading = false);
    }

    if (scope != null) {
      void invalidate() {
        if (!scope.isCurrent()) finish();
      }

      scope.changes.addListener(invalidate);
      _stopListening = () => scope.changes.removeListener(invalidate);
    }
    setState(() => _isLoading = true);
    try {
      DashboardAccountOptionPage? firstPage;
      Object? firstError;
      try {
        firstPage = await action.loadAccounts(
          search: '',
          selectedId: action.selectedAccountId,
        );
      } catch (error) {
        firstError = error;
      }
      if (!current()) return;
      setState(() => _isLoading = false);

      final selection = await _showDashboardAccountDialog(
        context,
        loc,
        initial: firstPage,
        initialError: firstError,
        loadAccounts: ({required search, cursor, selectedId}) async {
          const empty = DashboardAccountOptionPage(rows: [], nextCursor: null);
          if (!current()) return empty;
          final result = await action.loadAccounts(
            search: search,
            cursor: cursor,
            selectedId: selectedId,
          );
          return current() ? result : empty;
        },
        selectedId: action.selectedAccountId,
        selectedSharedKind: action.selectedSharedKind,
        points: action.points,
        accountPageLabel: action.accountPageLabel,
        scope: scope,
      );
      if (!current() || selection == null) return;
      if (selection.shouldOpenAccounts) {
        action.onOpenAccountPage();
        return;
      }

      final option = selection.account;
      setState(() => _isLoading = true);
      final kind = option?.sharedKind;
      if (option != null && kind != null) {
        try {
          await action.onSharedChanged?.call(option);
        } catch (_) {
          if (current()) _showMessage(loc.dashboardSettingSaveFailed);
        }
        return;
      }

      try {
        await action.onChanged(
          selection.shouldClear ? null : selection.account,
        );
      } catch (_) {
        if (current()) {
          _showMessage(loc.dashboardSettingSaveFailed);
        }
      }
    } catch (_) {
      if (current()) {
        _showMessage(loc.accountListLoadFailed);
      }
    } finally {
      finish();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

/// A one-time choice for the draft; it does not change the dashboard default.
Future<DashboardAccountOption?> pickDashboardAccountForEntry(
  BuildContext context, {
  required DashboardAccountLoader loadAccounts,
  required RouteViewScope scope,
  bool points = false,
}) async {
  bool isCurrent() => context.mounted && scope.isCurrent();
  if (!isCurrent()) return null;
  final loc = AppLocalizations.of(context)!;
  try {
    DashboardAccountOptionPage? first;
    Object? firstError;
    try {
      first = await loadAccounts(search: '');
    } catch (error) {
      firstError = error;
    }
    if (!isCurrent()) return null;
    final choice = await _showDashboardAccountDialog(
      context,
      loc,
      initial: first,
      initialError: firstError,
      points: points,
      temporary: true,
      loadAccounts: ({required search, cursor, selectedId}) async {
        if (!isCurrent()) {
          return const DashboardAccountOptionPage(rows: [], nextCursor: null);
        }
        return loadAccounts(
          search: search,
          cursor: cursor,
          selectedId: selectedId,
        );
      },
      scope: scope,
    );
    return isCurrent() ? choice?.account : null;
  } catch (_) {
    if (isCurrent()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.accountListLoadFailed)));
    }
    return null;
  }
}

/// One-time choices use the same chooser without the dashboard clear action.
Future<_DashboardAccountSelection?> _showDashboardAccountDialog(
  BuildContext context,
  AppLocalizations loc, {
  required DashboardAccountLoader loadAccounts,
  DashboardAccountOptionPage? initial,
  Object? initialError,
  String? selectedId,
  LedgerKind? selectedSharedKind,
  String? accountPageLabel,
  required bool points,
  bool temporary = false,
  RouteViewScope? scope,
}) async {
  final searchController = TextEditingController();
  final scroll = ScrollController();
  var search = '';
  bool current() => context.mounted && scope?.isCurrent() != false;
  LedgerPickerReader<DashboardAccountOption, Map<String, dynamic>> query(
    String search,
  ) => (cursor) async {
    final page = await loadAccounts(
      search: search,
      cursor: cursor,
      selectedId: selectedId,
    );
    return (rows: page.rows, next: page.nextCursor);
  };
  final pager =
      ControllerLedgerPickerPaging<
        DashboardAccountOption,
        Map<String, dynamic>
      >(
        isCurrent: current,
        keyOf: (row) => (row.id, row.sharedKind),
        read: query(''),
        initial: initial == null
            ? null
            : (rows: initial.rows, next: initial.nextCursor),
        initialError: initialError,
      );
  final route = protectedDialogRoute<_DashboardAccountSelection>(
    context: context,
    scope: scope,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final tone = points
          ? DashboardNotebookTone.honey
          : DashboardNotebookTone.clay;
      final accent = tone.accent(dialogContext);
      void choose(_DashboardAccountSelection choice) {
        if (current()) Navigator.pop(dialogContext, choice);
      }

      return Dialog(
        key: const ValueKey('dashboard-account-picker'),
        backgroundColor: notebookPaper(dialogContext),
        constraints: const BoxConstraints(maxWidth: 480),
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SizedBox(
          width: 480,
          height: MediaQuery.sizeOf(dialogContext).height * .72,
          child: Column(
            children: [
              Expanded(
                child: WidgetsLedgerPickerResults(
                  controller: pager,
                  searchController: searchController,
                  onSearchChanged: (value) {
                    final keyword = value.trim();
                    if (!current() || keyword == search) return;
                    search = keyword;
                    if (scroll.hasClients) scroll.jumpTo(0);
                    pager.changeQuery(
                      query(keyword),
                      debounce: const Duration(milliseconds: 300),
                    );
                  },
                  scrollController: scroll,
                  searching: () => search.isNotEmpty,
                  emptyMessage: loc.accountListEmpty,
                  emptyAction: accountPageLabel == null
                      ? null
                      : TextButton(
                          onPressed: () => choose(
                            const _DashboardAccountSelection.openAccounts(),
                          ),
                          child: Text(accountPageLabel),
                        ),
                  notebookHeader: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              points
                                  ? Icons.stars_outlined
                                  : Icons.account_balance_wallet_outlined,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  loc.selectAccount,
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: loc.cancel,
                              onPressed: () => Navigator.pop(dialogContext),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        if (temporary)
                          Text(
                            loc.dashboardAccountOneEntry,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  buildRow: (account) => WidgetsLedgerPickerAccountTile(
                    key: ValueKey(
                      'dashboard-account-option:${account.sharedKind?.name ?? 'own'}:${account.id}',
                    ),
                    name: account.name,
                    tags: [
                      if (account.sharedKind == null ||
                          account.category.trim().isNotEmpty)
                        _categoryLabel(loc, account.category, points: points),
                      if (account.sharedKind != null) loc.ledgerSharedAccount,
                    ],
                    accent: accent,
                    currentLabel:
                        !temporary &&
                            account.id == selectedId &&
                            account.sharedKind == selectedSharedKind
                        ? loc.dashboardAccountInUse
                        : null,
                    onTap: () {
                      if (pager.rows.contains(account)) {
                        choose(_DashboardAccountSelection.account(account));
                      }
                    },
                  ),
                ),
              ),
              if (!temporary && selectedId != null) ...[
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextButton(
                        onPressed: () =>
                            choose(const _DashboardAccountSelection.clear()),
                        child: Text(loc.dashboardAccountClearSelection),
                      ),
                      Text(
                        loc.dashboardAccountClearHint,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  pager.dispose();
  scroll.dispose();
  searchController.dispose();
  return result;
}

String _categoryLabel(
  AppLocalizations loc,
  String category, {
  required bool points,
}) => switch (ModelLedgerAccountCategory.normalize(category)) {
  AccountCategory.project => points ? loc.pointGroup : loc.accountProject,
  AccountCategory.master => loc.accountMaster,
  AccountCategory.personal => loc.accountPersonal,
};
