import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';

class PageAccountingList extends StatefulWidget {
  const PageAccountingList({super.key});

  @override
  State<PageAccountingList> createState() => _PageAccountingListState();
}

class _PageAccountingListState extends State<PageAccountingList> {
  final TextEditingController _accountSearchController =
      TextEditingController();
  bool _didLoadInitialData = false;

  @override
  void dispose() {
    _accountSearchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitialData) return;
    _didLoadInitialData = true;
    final controller = context.read<ControllerAccountingList>();
    // 延後到 build 完成再呼叫
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await controller.setCategory(AccountCategory.personal.name);
      if (!mounted) return;
      await controller.loadMainCurrency();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: Selector<ControllerAccountingList, String>(
        selector: (_, controller) => controller.category,
        builder: (context, category, _) => WidgetsLedgerAccountCategoryBar(
          category: ModelLedgerAccountCategory.normalize(category),
          onChanged: (value) =>
              context.read<ControllerAccountingList>().setCategory(value.name),
        ),
      ),
      floatingActionButton: LedgerAccountAddButton(
        points: false,
        onPressed: () => _showAddDialog(context),
      ),
    );
  }

  Widget _buildBody() {
    final scope = context.watch<ModelAuthView?>()?.dataScope;
    final owner = scope?.account;
    return Consumer<ControllerAccountingList>(
      builder: (context, controller, _) {
        final accounts = controller.accounts;
        final showShares =
            owner != null &&
            scope?.storage.name == 'cloud' &&
            (!controller.isLoading || accounts.isNotEmpty) &&
            controller.searchQuery.isEmpty;
        final sharedOffset = showShares ? 1 : 0;
        final contentCount = accounts.length + sharedOffset;
        return WidgetsLedgerAccountOverview(
          search: WidgetsAccountSearchField(
            controller: _accountSearchController,
            hintText: AppLocalizations.of(context)!.accountName,
            onChanged: controller.updateSearchQueryDebounced,
            onClear: () => controller.applySearchQuery(''),
          ),
          loading: controller.isLoading,
          failed: controller.loadError != null,
          onRetry: () => controller.loadAccounts(),
          itemCount: contentCount,
          footer: controller.accountFooter,
          onLoadMore: controller.loadMoreAccounts,
          itemBuilder: (context, index) {
            if (showShares && index == 0) {
              return SharedLedgerOverview(
                key: ValueKey(owner),
                kind: LedgerKind.accounting,
              );
            }
            final account = accounts[index - sharedOffset];
            return _AccountCard(
              key: ValueKey(account.id),
              accountId: account.id,
            );
          },
        );
      },
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final controller = context.read<ControllerAccountingList>();
    final auth = context.read<ModelAuthView>();
    final scope = auth.dataScope;
    final routeScope = capturePersonalDataRouteScope(
      context.read<ControllerAuth>(),
    );
    final saved = await showProtectedDialog<bool>(
      context: context,
      scope: routeScope,
      builder: (_) => WidgetsLedgerAccountForm(
        isPoints: false,
        category: ModelLedgerAccountCategory.normalize(controller.category),
        editCategory: true,
        editCurrency: true,
        currency: controller.mainCurrency,
        onSave: (draft) async {
          if (!context.mounted ||
              auth.dataScope != scope ||
              !routeScope.isCurrent()) {
            throw StateError('Account scope changed');
          }
          await controller.createAccount(
            name: draft.name,
            accountCategory: draft.category,
            requestedCurrency: draft.currency,
          );
        },
      ),
    );
    if (mounted &&
        saved == true &&
        auth.dataScope == scope &&
        controller.searchQuery.isEmpty) {
      _accountSearchController.clear();
    }
  }
}

class _AccountCard extends StatelessWidget {
  final String accountId;

  const _AccountCard({super.key, required this.accountId});

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ControllerAccountingList>();
    final auth = context.watch<ModelAuthView>();
    final loc = AppLocalizations.of(context)!;
    return Selector<ControllerAccountingList, ModelAccountingAccount?>(
      selector: (_, c) => c.getAccountById(accountId),
      shouldRebuild: (prev, next) {
        if (prev == null && next == null) return false;
        if (prev == null || next == null) return true;
        return !identical(prev, next) ||
            prev.balance != next.balance ||
            prev.currency != next.currency ||
            prev.masterGraphUrl != next.masterGraphUrl;
      },
      builder: (context, account, _) {
        if (account == null) {
          return const SizedBox.shrink();
          // 或 return Center(child: CircularProgressIndicator());
        }
        final session = context.read<ControllerAuth>();
        final dataScope = capturePersonalDataRouteScope(session);
        final accountRevision = session.accountScopeRevision;
        final imageScope = (
          changes: Listenable.merge([dataScope.changes, session.offline]),
          isCurrent: () =>
              dataScope.isCurrent() &&
              session.accountScopeRevision == accountRevision &&
              !session.isOfflineUnlocked,
        );
        final storage = auth.dataScope.storage;

        return WidgetsLedgerAccountCard(
          title: account.accountName == auth.account
              ? loc.accountDefault
              : account.accountName,
          onOpen: () async {
            var recordsChanged = false;
            await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => PageAccountingDetail(
                  service: context.read<ServiceAccounting>(),
                  account: account,
                  onRecordsChanged: () => recordsChanged = true,
                ),
              ),
            );
            if (context.mounted && recordsChanged) {
              await controller.refreshAccount(account.id);
            }
          },
          image: AccountImageTile(
            previewScope: imageScope,
            name: account.accountName,
            imageBytes: account.masterGraphUrl,
            loadThumbnail: () => const RepositoryAccountImage().read(
              table: TableNames.accountingAccount,
              accountId: account.id,
              owner: auth.account ?? '',
              thumbnail: true,
              storage: storage,
              isCurrent: imageScope.isCurrent,
            ),
            loadImage: () => const RepositoryAccountImage().read(
              table: TableNames.accountingAccount,
              accountId: account.id,
              owner: auth.account ?? '',
              storage: storage,
              isCurrent: imageScope.isCurrent,
            ),
            changeImage: () async {
              final scope = auth.dataScope;
              await runLedgerAccountImageChange(
                isCurrent: () => context.mounted && auth.dataScope == scope,
                save: (picked) => context
                    .read<ControllerAccountingList>()
                    .updateAccountImage(account.id, picked),
              );
            },
          ),
          totals: WidgetsRecordTotals(
            accountId: account.id,
            accountName: account.accountName,
            kind: RecordStatisticsKind.accounting,
            currency: account.currency,
            total: account.balance,
            revision: account,
          ),
          belowTotals: auth.dataScope.storage.name == 'cloud'
              ? LedgerReviewButton(
                  kind: LedgerKind.accounting,
                  accountId: account.id,
                  pagePendingCount: account.pendingProposalCount,
                  onApproved: () => controller.refreshAccount(account.id),
                )
              : null,
          actions: [
            LedgerAccountEditButton(
              onPressed: () {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                final controller = context.read<ControllerAccountingList>();
                showLedgerAccountIdentityEditor(
                  context,
                  name: account.accountName,
                  category: account.category,
                  points: false,
                  scope: routeScope,
                  onSave: (draft) {
                    if (auth.dataScope != scope || !routeScope.isCurrent()) {
                      throw StateError('Account scope changed');
                    }
                    return controller.editAccount(
                      accountId: account.id,
                      name: draft.name,
                      category: draft.category,
                    );
                  },
                );
              },
            ),
            Builder(
              builder: (context) {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                bool current() =>
                    context.mounted &&
                    auth.dataScope == scope &&
                    routeScope.isCurrent();
                return LedgerCurrencyActionButton(
                  isCurrent: current,
                  scope: routeScope,
                  save: (selected) => controller.changeMainCurrency(
                    accountId: account.id,
                    currency: selected,
                  ),
                  refresh: () async {
                    await controller.refreshAccount(
                      account.id,
                      onlyThisAccount: true,
                    );
                    if (!current()) return;
                    final dashboard = context.read<ControllerDashboard?>();
                    if (dashboard != null &&
                        dashboard.setting.accountingAccountId == account.id &&
                        dashboard.sharedLedger(points: false) == null) {
                      await dashboard.refreshAccounting(accountId: account.id);
                    }
                  },
                );
              },
            ),
            if (auth.dataScope.storage.name == 'cloud')
              LedgerSharingButton(
                kind: LedgerKind.accounting,
                accountId: account.id,
              ),
            // ===== 刪除 =====
            IconButton(
              tooltip: loc.delete,
              icon: const Icon(Icons.delete),
              color: Colors.redAccent,
              onPressed: () async {
                final scope = auth.dataScope;
                await runLedgerAccountDeletion(
                  context,
                  name: account.accountName,
                  isCurrent: () => auth.dataScope == scope,
                  scope: capturePersonalDataRouteScope(
                    context.read<ControllerAuth>(),
                  ),
                  remove: () => controller.deleteAccount(accountId: account.id),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
