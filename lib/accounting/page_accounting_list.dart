import 'package:flutter/material.dart';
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
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';

class PageAccountingList extends StatefulWidget {
  const PageAccountingList({super.key});

  @override
  State<PageAccountingList> createState() => _PageAccountingListState();
}

class _PageAccountingListState extends State<PageAccountingList>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _accountSearchController =
      TextEditingController();
  bool _didLoadInitialData = false;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);
    _tabController.index = 0;
    final controller = context.read<ControllerAccountingList>();
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      switch (_tabController.index) {
        case 0:
          controller.setCategory(AccountCategory.personal.name);
          break;
        case 1:
          controller.setCategory(AccountCategory.project.name);
          break;
        case 2:
          controller.setCategory(AccountCategory.master.name);
          break;
      }
    });
  }

  @override
  void dispose() {
    _accountSearchController.dispose();
    _tabController.dispose();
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
      bottomNavigationBar: WidgetsLedgerAccountCategoryBar(
        controller: _tabController,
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
        final showFooter =
            accounts.isNotEmpty &&
            (controller.hasMore ||
                controller.isLoadingMore ||
                controller.loadMoreError != null ||
                controller.hasRequestedMore);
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
          itemCount: contentCount + (showFooter ? 1 : 0),
          itemBuilder: (context, index) {
            if (showFooter && index == contentCount) {
              return WidgetsLoadMore(
                owner: controller,
                hasMore: controller.hasMore,
                count: accounts.length,
                scope: controller.category,
                loading: controller.isLoadingMore,
                error: controller.loadMoreError,
                onLoadMore: controller.loadMoreAccounts,
              );
            }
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
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => WidgetsLedgerAccountForm(
        isPoints: false,
        category: ModelLedgerAccountCategory.normalize(controller.category),
        editCategory: true,
        editCurrency: true,
        currency: controller.mainCurrency,
        onSave: (draft) async {
          if (!context.mounted || auth.dataScope != scope) {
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
            name: account.accountName,
            imageBytes: account.masterGraphUrl,
            loadThumbnail: () => const RepositoryAccountImage().read(
              table: TableNames.accountingAccount,
              accountId: account.id,
              owner: auth.account ?? '',
              thumbnail: true,
              storage: auth.dataScope.storage,
            ),
            loadImage: () => const RepositoryAccountImage().read(
              table: TableNames.accountingAccount,
              accountId: account.id,
              owner: auth.account ?? '',
            ),
            changeImage: () async {
              final scope = auth.dataScope;
              final picked = await pickLedgerAccountImage();
              if (picked != null &&
                  context.mounted &&
                  auth.dataScope == scope) {
                await context
                    .read<ControllerAccountingList>()
                    .updateAccountImage(account.id, picked);
              }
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
                final controller = context.read<ControllerAccountingList>();
                showLedgerAccountIdentityEditor(
                  context,
                  name: account.accountName,
                  category: account.category,
                  points: false,
                  onSave: (draft) {
                    if (auth.dataScope != scope) {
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
            //幣別切換按鈕
            IconButton(
              tooltip: loc.accountSwitchCurrency,
              icon: const Icon(Icons.currency_exchange),
              onPressed: () async {
                final scope = auth.dataScope;
                final selected = await chooseLedgerAccountCurrency(context);

                if (selected != null &&
                    context.mounted &&
                    auth.dataScope == scope) {
                  await controller.changeMainCurrency(
                    accountId: account.id,
                    currency: selected,
                  );
                  if (context.mounted && auth.dataScope == scope) {
                    final dashboard = context.read<ControllerDashboard?>();
                    if (dashboard != null &&
                        dashboard.setting.accountingAccountId == account.id &&
                        dashboard.sharedLedger(points: false) == null) {
                      await dashboard.refreshAccounting(accountId: account.id);
                    }
                  }
                }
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
                final confirm = await confirmLedgerAccountDeletion(
                  context,
                  account.accountName,
                );
                if (confirm && context.mounted && auth.dataScope == scope) {
                  await controller.deleteAccount(accountId: account.id);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
