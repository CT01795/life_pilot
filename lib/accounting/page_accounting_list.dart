import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/widgets_account_image_dialog.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/widgets_ledger_overview_navigation.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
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
          hasOwnAccounts: accounts.isNotEmpty,
          searching: controller.searchQuery.trim().isNotEmpty,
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
              overviewContext: this.context,
            );
          },
        );
      },
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final controller = context.read<ControllerAccountingList>();
    final browseCurrent = controller.captureAccountBrowse();
    final routeScope = capturePersonalDataRouteScope(
      context.read<ControllerAuth>(),
    );
    await showLedgerAccountCreator(
      context,
      scope: routeScope,
      points: false,
      category: ModelLedgerAccountCategory.normalize(controller.category),
      currency: controller.newAccountCurrency,
      onSave: (draft) async => (await controller.createAccount(
        name: draft.name,
        accountCategory: draft.category,
        requestedCurrency: draft.currency,
        canRefresh: () => mounted && routeScope.isCurrent() && browseCurrent(),
      )).feedback,
    );
  }
}

class _AccountCard extends StatelessWidget {
  final String accountId;
  final BuildContext overviewContext;

  const _AccountCard({
    super.key,
    required this.accountId,
    required this.overviewContext,
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ControllerAccountingList>();
    final auth = context.watch<ModelAuthView>();
    final loc = AppLocalizations.of(context)!;
    return Selector<ControllerAccountingList, (ModelAccountingAccount?, int)>(
      selector: (_, c) =>
          (c.getAccountById(accountId), c.imageRevision(accountId)),
      builder: (context, selection, _) {
        final (account, revision) = selection;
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
        bool canViewImage() =>
            context.mounted &&
            imageScope.isCurrent() &&
            controller.getAccountById(account.id) != null;
        final images = controller.accountImages(account.id, canViewImage);

        return WidgetsLedgerAccountCard(
          title: account.accountName == auth.account
              ? loc.accountDefault
              : account.accountName,
          unit: account.currency,
          onChangeImage: () async {
            final target = controller.captureAccountImageTarget(account.id);
            await runLedgerAccountImageChange(
              context,
              name: account.accountName,
              scope: (
                changes: Listenable.merge([
                  imageScope.changes,
                  controller.accountImageChanges,
                ]),
                isCurrent: () => canViewImage() && target(),
              ),
              save: images.save,
            );
          },
          onOpen: () async {
            final service = context.read<ServiceAccounting>();
            await openLedgerOverviewDetail(
              context: context,
              opening: controller.overviewOpening,
              scope: imageScope,
              buildDetail: (changed) => PageAccountingDetail(
                service: service,
                account: account,
                onRecordsChanged: changed,
              ),
              refreshAccount: () => controller.refreshAccount(account.id),
            );
          },
          image: AccountImageTile(
            size: 64,
            capturePreviewTarget: () =>
                controller.captureAccountImageTarget(account.id),
            previewScope: (
              changes: Listenable.merge([
                imageScope.changes,
                controller.accountImageChanges,
              ]),
              isCurrent: canViewImage,
            ),
            name: account.accountName,
            imageRevision: revision,
            loadThumbnail: images.thumbnail,
            loadImage: images.original,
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
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(loc.edit),
              onTap: () {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                final controller = context.read<ControllerAccountingList>();
                showLedgerAccountIdentityEditor(
                  overviewContext,
                  name: account.accountName,
                  category: account.category,
                  currency: account.currency,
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
                  accountName: account.accountName == auth.account
                      ? loc.accountDefault
                      : account.accountName,
                  currentCurrency: account.currency,
                  scope: (changes: routeScope.changes, isCurrent: current),
                  save: (selected) => controller.changeMainCurrency(
                    accountId: account.id,
                    currency: selected,
                  ),
                  refresh: () => controller.refreshAfterMainCurrencyChange(
                    account.id,
                    isCurrent: current,
                    refreshSummary: current()
                        ? context
                              .read<ControllerDashboard?>()
                              ?.refreshAccountingIfSelected
                        : null,
                  ),
                );
              },
            ),
            if (auth.dataScope.storage.name == 'cloud')
              LedgerSharingButton(
                kind: LedgerKind.accounting,
                accountId: account.id,
              ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(loc.delete),
              onTap: () async {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                await runLedgerAccountDeletion(
                  context,
                  name: account.accountName,
                  category: ModelLedgerAccountCategory.normalize(
                    account.category,
                  ),
                  deviceOnly: scope.storage.name != 'cloud',
                  currency: account.currency,
                  scope: (
                    changes: Listenable.merge([auth, routeScope.changes]),
                    isCurrent: () =>
                        auth.dataScope == scope && routeScope.isCurrent(),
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
