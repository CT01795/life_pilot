import 'dart:async';

import 'package:life_pilot/accounting/controller_ledger_picker_paging.dart';
import 'package:life_pilot/accounting/widgets_ledger_picker_results.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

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
  const _DashboardAccountSelection.account(this.account) : shouldClear = false;

  const _DashboardAccountSelection.clear() : account = null, shouldClear = true;

  final DashboardAccountOption? account;
  final bool shouldClear;
}

typedef DashboardAccountLoader =
    Future<DashboardAccountOptionPage> Function({
      required String search,
      Map<String, dynamic>? cursor,
      String? selectedId,
    });
typedef DashboardAccountChanged =
    Future<void> Function(DashboardAccountOption? account);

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
  });

  final IconData icon;
  final String? selectedAccountId;
  final String? selectedAccountName;
  final DashboardAccountLoader loadAccounts;
  final DashboardAccountChanged onChanged;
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

      if (firstPage?.rows.isEmpty == true) {
        await _showEmptyAccountDialog(loc, action, scope, current);
        return;
      }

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
        scope: scope,
      );
      if (!current() || selection == null) return;

      final option = selection.account;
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

  Future<void> _showEmptyAccountDialog(
    AppLocalizations loc,
    DashboardAccountSelector action,
    RouteViewScope? scope,
    bool Function() current,
  ) => showProtectedDialog<void>(
    context: context,
    scope: scope,
    builder: (dialogContext) => AlertDialog(
      content: Text(loc.accountListEmpty),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(loc.cancel),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            if (current()) action.onOpenAccountPage();
          },
          child: Text(action.accountPageLabel),
        ),
      ],
    ),
  );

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
  required bool Function() isCurrent,
  RouteViewScope? scope,
}) async {
  final loc = AppLocalizations.of(context)!;
  try {
    DashboardAccountOptionPage? first;
    Object? firstError;
    try {
      first = await loadAccounts(search: '');
    } catch (error) {
      firstError = error;
    }
    if (!context.mounted || !isCurrent()) return null;
    final choice = await _showDashboardAccountDialog(
      context,
      loc,
      initial: first,
      initialError: firstError,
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
    return context.mounted && isCurrent() ? choice?.account : null;
  } catch (_) {
    if (context.mounted && isCurrent()) {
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
  RouteViewScope? scope,
}) async {
  final searchController = TextEditingController();
  final scroll = ScrollController();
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
        isCurrent: () => context.mounted && scope?.isCurrent() != false,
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
    builder: (dialogContext) => AlertDialog(
      title: Text(loc.selectAccount),
      contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      content: SizedBox(
        width: MediaQuery.sizeOf(dialogContext).width.clamp(0, 420).toDouble(),
        height: MediaQuery.sizeOf(dialogContext).height * 0.6,
        child: Column(
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: loc.search,
              ),
              onChanged: (value) {
                if (scroll.hasClients) scroll.jumpTo(0);
                pager.changeQuery(
                  query(value.trim()),
                  debounce: const Duration(milliseconds: 300),
                );
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: WidgetsLedgerPickerResults(
                controller: pager,
                scrollController: scroll,
                leading: selectedId == null
                    ? null
                    : ListTile(
                        leading: const Icon(Icons.clear),
                        title: Text(loc.clear),
                        onTap: () => Navigator.pop(
                          dialogContext,
                          const _DashboardAccountSelection.clear(),
                        ),
                      ),
                buildRow: (account) => ListTile(
                  title: Text(account.name),
                  subtitle: Text(
                    account.sharedKind == null
                        ? _categoryLabel(loc, account.category)
                        : loc.ledgerSharedAccount,
                  ),
                  onTap: () => Navigator.pop(
                    dialogContext,
                    _DashboardAccountSelection.account(account),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  pager.dispose();
  scroll.dispose();
  searchController.dispose();
  return result;
}

String _categoryLabel(AppLocalizations loc, String category) =>
    switch (category) {
      'project' => loc.accountProject,
      'master' => loc.accountMaster,
      _ => loc.accountPersonal,
    };
