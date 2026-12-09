import 'dart:async';

import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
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
        onPressed: _isLoading ? null : () => _selectAccount(loc),
      ),
    );
  }

  Future<void> _selectAccount(AppLocalizations loc) async {
    if (_isLoading) return;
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
      final firstPage = await action.loadAccounts(
        search: '',
        selectedId: action.selectedAccountId,
      );
      if (!current()) return;
      final accounts = firstPage.rows.toList(growable: true);

      if (accounts.isEmpty) {
        await _showEmptyAccountDialog(loc, action, scope, current);
        return;
      }

      final selection = await _showDashboardAccountDialog(
        context,
        loc,
        accounts,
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
        initialCursor: firstPage.nextCursor,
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
    final first = await loadAccounts(search: '');
    if (!context.mounted || !isCurrent()) return null;
    final choice = await _showDashboardAccountDialog(
      context,
      loc,
      first.rows.toList(),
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
      initialCursor: first.nextCursor,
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
  AppLocalizations loc,
  List<DashboardAccountOption> accounts, {
  required DashboardAccountLoader loadAccounts,
  required Map<String, dynamic>? initialCursor,
  String? selectedId,
  RouteViewScope? scope,
}) async {
  void showError() {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.accountListLoadFailed)));
    }
  }

  var cursor = initialCursor;
  var loadingMore = false;
  var searchFailed = false;
  var search = '';
  var searchRevision = 0;
  Timer? debounce;
  final searchController = TextEditingController();
  final route = protectedDialogRoute<_DashboardAccountSelection>(
    context: context,
    scope: scope,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, update) {
          final hasClearOption = selectedId != null;
          final accountCount = accounts.length + (hasClearOption ? 1 : 0);
          final itemCount = accountCount + 1;
          final maxContentHeight =
              MediaQuery.sizeOf(dialogContext).height * 0.6;
          final contentHeight = (itemCount * 72.0 + 60.0)
              .clamp(0.0, maxContentHeight)
              .toDouble();

          return AlertDialog(
            title: Text(loc.selectAccount),
            contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            content: SizedBox(
              width: MediaQuery.sizeOf(
                dialogContext,
              ).width.clamp(0, 420).toDouble(),
              height: contentHeight,
              child: Column(
                children: [
                  TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: loc.search,
                    ),
                    onChanged: (value) {
                      debounce?.cancel();
                      final revision = ++searchRevision;
                      search = value.trim();
                      update(() {
                        accounts.clear();
                        cursor = null;
                        searchFailed = false;
                        loadingMore = true;
                      });
                      debounce = Timer(
                        const Duration(milliseconds: 300),
                        () async {
                          if (!dialogContext.mounted ||
                              revision != searchRevision) {
                            return;
                          }
                          try {
                            final page = await loadAccounts(
                              search: search,
                              selectedId: selectedId,
                            );
                            if (!dialogContext.mounted ||
                                revision != searchRevision) {
                              return;
                            }
                            update(() {
                              accounts
                                ..clear()
                                ..addAll(page.rows);
                              cursor = page.nextCursor;
                            });
                          } catch (_) {
                            if (dialogContext.mounted &&
                                revision == searchRevision) {
                              update(() => searchFailed = true);
                              showError();
                            }
                          } finally {
                            if (dialogContext.mounted &&
                                revision == searchRevision) {
                              update(() => loadingMore = false);
                            }
                          }
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  if (accounts.isEmpty && !loadingMore)
                    Text(
                      searchFailed
                          ? loc.accountListLoadFailed
                          : loc.accountListEmpty,
                    ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: itemCount,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, index) {
                        if (index == accountCount) {
                          return WidgetsLoadMore(
                            hasMore: cursor != null,
                            loading: loadingMore,
                            count: accounts.length,
                            scope: (selectedId, searchRevision),
                            onLoadMore: () async {
                              final revision = searchRevision;
                              update(() => loadingMore = true);
                              try {
                                final page = await loadAccounts(
                                  search: search,
                                  cursor: cursor,
                                  selectedId: selectedId,
                                );
                                if (!dialogContext.mounted ||
                                    revision != searchRevision) {
                                  return;
                                }
                                update(() {
                                  accounts.addAll(
                                    page.rows.where(
                                      (row) => !accounts.any(
                                        (existing) =>
                                            existing.id == row.id &&
                                            existing.sharedKind ==
                                                row.sharedKind,
                                      ),
                                    ),
                                  );
                                  cursor = page.nextCursor;
                                });
                              } catch (_) {
                                if (dialogContext.mounted) {
                                  showError();
                                }
                                rethrow;
                              } finally {
                                if (dialogContext.mounted &&
                                    revision == searchRevision) {
                                  update(() => loadingMore = false);
                                }
                              }
                            },
                          );
                        }
                        if (hasClearOption && index == 0) {
                          return ListTile(
                            leading: const Icon(Icons.clear),
                            title: Text(loc.clear),
                            onTap: () => Navigator.pop(
                              dialogContext,
                              const _DashboardAccountSelection.clear(),
                            ),
                          );
                        }

                        final accountIndex = index - (hasClearOption ? 1 : 0);
                        final account = accounts[accountIndex];
                        return ListTile(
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
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  debounce?.cancel();
  await route.completed;
  searchController.dispose();
  return result;
}

String _categoryLabel(AppLocalizations loc, String category) =>
    switch (category) {
      'project' => loc.accountProject,
      'master' => loc.accountMaster,
      _ => loc.accountPersonal,
    };
