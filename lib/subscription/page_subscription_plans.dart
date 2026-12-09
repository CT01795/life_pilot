import 'package:flutter/material.dart';
import 'package:life_pilot/subscription/billing_cycle_labels.dart';
import 'package:life_pilot/subscription/model_billing_cycle.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_subscription_usage.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/subscription/subscription_constants.dart';
import 'package:life_pilot/subscription/subscription_entitlement_utils.dart';
import 'package:life_pilot/subscription/subscription_expiry_schedule.dart';
import 'package:life_pilot/subscription/subscription_quota_presentation.dart';
import 'package:life_pilot/subscription/widgets_admin_pricing_editor.dart';
import 'package:life_pilot/subscription/widgets_admin_subscription_editor.dart';
import 'package:life_pilot/subscription/widgets_admin_quota_free_period.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/vendor/widgets_admin_vendor_pricing.dart';

class PageSubscriptionPlans extends StatefulWidget {
  const PageSubscriptionPlans({super.key});

  @override
  State<PageSubscriptionPlans> createState() => _PageSubscriptionPlansState();
}

class _PageSubscriptionPlansState extends State<PageSubscriptionPlans> {
  late Future<List<SubscriptionPricingVersion>> _pricingVersions;
  List<SubscriptionPricingVersion> _availableVersions = const [];
  SubscriptionPricingVersion? _latestFreeCloudVersion;
  SubscriptionPricingVersion? _latestFreeLocalVersion;
  SubscriptionPricingVersion? _latestCloudVersion;
  SubscriptionPricingVersion? _latestLocalVersion;
  int _adminSubscriptionEditorRevision = 0;
  BillingCycle _billingCycle = BillingCycle.month;

  void _selectBillingCycle(BillingCycle cycle) {
    setState(() {
      _billingCycle = cycle;
      _latestCloudVersion = _availableVersions
          .where(
            (v) =>
                v.storagePlan == 'cloud' &&
                v.priceTwd > 0 &&
                v.billingCycle == cycle,
          )
          .firstOrNull;
      _latestLocalVersion = _availableVersions
          .where(
            (v) =>
                v.storagePlan == 'local' &&
                v.priceTwd > 0 &&
                v.billingCycle == cycle,
          )
          .firstOrNull;
    });
  }

  @override
  void initState() {
    super.initState();
    _reloadPricingVersions();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ControllerAuth>().refreshSubscriptionUsage();
      }
    });
  }

  void _reloadPricingVersions() {
    final future = ServiceSubscription().fetchPricingVersions(
      displayOnly: true,
    );
    _pricingVersions = future;
    future.then<void>(
      (versions) {
        if (!mounted) return;
        setState(() {
          _availableVersions = versions;
          _latestFreeCloudVersion = versions
              .where(
                (version) =>
                    version.storagePlan == SubscriptionStoragePlan.cloud &&
                    version.quarterlyPriceTwd == 0,
              )
              .firstOrNull;
          _latestCloudVersion = versions
              .where(
                (version) =>
                    version.storagePlan == SubscriptionStoragePlan.cloud &&
                    version.quarterlyPriceTwd > 0 &&
                    version.billingCycle == _billingCycle,
              )
              .firstOrNull;
          _latestLocalVersion = versions
              .where(
                (version) =>
                    version.storagePlan == SubscriptionStoragePlan.local &&
                    version.priceTwd > 0 &&
                    version.billingCycle == _billingCycle,
              )
              .firstOrNull;
          _latestFreeLocalVersion = versions
              .where(
                (version) =>
                    version.storagePlan == 'local' && version.priceTwd == 0,
              )
              .firstOrNull;
          _adminSubscriptionEditorRevision++;
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        // The FutureBuilder displays the failure and offers retry.
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final auth = context.watch<ControllerAuth>();
    final canUsePoints = context.select<ControllerPageMain, bool>(
      (controller) => controller.canAccess(PageType.pointsRecord),
    );
    final canUseGame = context.select<ControllerPageMain, bool>(
      (controller) => controller.canAccess(PageType.game),
    );
    bool showResource(String resource) => shouldShowSubscriptionResource(
      resource,
      canUsePoints: canUsePoints,
      canUseGame: canUseGame,
    );
    final subscription = auth.subscription;
    final localStorageSelected =
        auth.preferredStorage == DataStorageLocation.local;
    bool showStorageResource(String resource) =>
        showResource(resource) &&
        (!localStorageSelected ||
            SubscriptionResource.isLocalRecordQuota(resource));
    final currentStoragePlan = auth.preferredStorage.name;
    final now = DateTime.now();
    final currentEntitlements = activeSubscriptionEntitlements(
      subscription.entitlements,
      storagePlan: currentStoragePlan,
      now: now,
    );
    final hasCurrentPaidPlan = localStorageSelected
        ? auth.hasActiveLocalSubscription
        : currentEntitlements.isNotEmpty ||
              subscription.isPlus &&
                  subscription.storagePlan == SubscriptionStoragePlan.cloud &&
                  (subscription.currentPeriodEnd?.isAfter(now) ?? true);
    final currentPricingVersion = localStorageSelected
        ? hasCurrentPaidPlan
              ? _availableVersions
                        .where(
                          (version) =>
                              version.storagePlan ==
                                  SubscriptionStoragePlan.local &&
                              version.name == subscription.pricingVersionName,
                        )
                        .firstOrNull ??
                    _latestLocalVersion
              : auth.hasLocalFreePlan
              ? _latestFreeLocalVersion
              : null
        : hasCurrentPaidPlan
        ? _availableVersions
              .where(
                (version) =>
                    version.storagePlan == SubscriptionStoragePlan.cloud &&
                    version.name == subscription.pricingVersionName,
              )
              .firstOrNull
        : _latestFreeCloudVersion;
    final displayedUsage = Map<String, SubscriptionUsage>.from(
      subscription.usage,
    );
    if (currentPricingVersion != null) {
      for (final entry in currentPricingVersion.quotas.entries) {
        if (entry.key == SubscriptionResource.answerHistoryDays) continue;
        if (!showStorageResource(entry.key)) {
          continue;
        }
        final current = displayedUsage[entry.key];
        displayedUsage[entry.key] = SubscriptionUsage(
          resource: entry.key,
          used: current?.used ?? 0,
          quota: auth.isSysAdmin
              ? -1
              : current?.quota ??
                    ((currentPricingVersion.storagePlan ==
                                SubscriptionStoragePlan.local &&
                            localQuotaIsUnlimited(entry.key, entry.value))
                        ? -1
                        : entry.value *
                              (hasCurrentPaidPlan
                                  ? subscription.quotaMultiplier
                                  : 1)),
        );
      }
    }
    final fallbackQuotas = currentStoragePlan == SubscriptionStoragePlan.cloud
        ? _latestFreeCloudVersion?.quotas ?? const <String, int>{}
        : auth.hasLocalFreePlan
        ? _latestFreeLocalVersion?.quotas ?? const <String, int>{}
        : const <String, int>{};
    final quotaExpiryStages = buildSubscriptionQuotaExpiryStages(
      currentEntitlements,
      fallbackQuotas: fallbackQuotas,
    ).take(2).toList(growable: false);
    final endDate =
        latestEntitlementEnd(currentEntitlements) ??
        (hasCurrentPaidPlan && subscription.storagePlan == currentStoragePlan
            ? subscription.currentPeriodEnd
            : null);
    final expiryReminder = buildSubscriptionExpiryReminder(
      currentEntitlements,
      now: now,
      fallbackQuotas: fallbackQuotas,
    );
    final dates = MaterialLocalizations.of(context);
    String? formatDate(DateTime? value) =>
        formatSubscriptionDate(dates, value, now: now);

    final endLabel = formatDate(endDate);
    final graceLabel = formatDate(subscription.downgradeGraceEndsAt);
    final fallbackExpiryDays = endDate == null
        ? null
        : (endDate.toLocal().difference(now).inHours / 24).ceil();
    final overages = personalStorageOverages(
      displayedUsage.values.where(
        (usage) => showStorageResource(usage.resource),
      ),
      storesLocally: localStorageSelected,
    ).toList(growable: false);
    final localCloudSubmissions = localStorageSelected
        ? displayedUsage.values
              .where(
                (usage) =>
                    SubscriptionResource.isPublicSubmission(usage.resource),
              )
              .toList(growable: false)
        : const <SubscriptionUsage>[];

    return Scaffold(
      appBar: AppBar(title: Text(loc.subscriptionPlansTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<BillingCycle>(
            initialValue: _billingCycle,
            isExpanded: true,
            decoration: InputDecoration(labelText: loc.billingCycle),
            items: [
              for (final cycle in BillingCycle.values)
                DropdownMenuItem(
                  value: cycle,
                  child: Text(billingCycleLabel(loc, cycle)),
                ),
            ],
            onChanged: (value) => _selectBillingCycle(value!),
          ),
          Gaps.h12,
          Card(
            child: ListTile(
              leading: Icon(
                auth.isSysAdmin
                    ? Icons.admin_panel_settings_outlined
                    : hasCurrentPaidPlan
                    ? Icons.workspace_premium
                    : Icons.person,
              ),
              title: Text(
                auth.isSysAdmin
                    ? loc.subscriptionCurrentAdmin
                    : localStorageSelected
                    ? (hasCurrentPaidPlan
                          ? loc.subscriptionCurrentLocalPlus
                          : auth.hasLocalFreePlan
                          ? loc.subscriptionLocalFreeName
                          : auth.quotaFreePeriodActive
                          ? loc.subscriptionCurrentLocalPromotion
                          : loc.subscriptionCurrentLocalInactive)
                    : hasCurrentPaidPlan
                    ? loc.subscriptionCurrentCloudPlus
                    : loc.subscriptionCurrentFree,
              ),
              subtitle:
                  localStorageSelected &&
                      !auth.canUseLocalStorage &&
                      !auth.isSysAdmin
                  ? Text(loc.localSubscriptionRequiredForChanges)
                  : endLabel != null
                  ? Text(loc.subscriptionValidUntil(endLabel))
                  : auth.isSysAdmin ||
                        hasCurrentPaidPlan ||
                        (localStorageSelected && auth.hasLocalFreePlan)
                  ? null
                  : Text(loc.subscriptionInactiveAccountWarning),
            ),
          ),
          if (!auth.isSysAdmin &&
              hasCurrentPaidPlan &&
              ((expiryReminder?.kind == SubscriptionExpiryReminderKind.all) ||
                  (expiryReminder == null &&
                      currentEntitlements.isEmpty &&
                      fallbackExpiryDays != null &&
                      fallbackExpiryDays >= 0 &&
                      fallbackExpiryDays <= 15))) ...[
            Gaps.h12,
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: ListTile(
                leading: const Icon(Icons.notification_important_outlined),
                title: Text(
                  loc.subscriptionExpiringSoon(
                    expiryReminder?.days ?? fallbackExpiryDays!,
                  ),
                ),
                subtitle: Text(
                  localStorageSelected
                      ? loc.subscriptionExpiringLocalImpact
                      : loc.subscriptionExpiringCloudImpact,
                ),
              ),
            ),
          ],
          if (!auth.isSysAdmin &&
              hasCurrentPaidPlan &&
              expiryReminder?.kind ==
                  SubscriptionExpiryReminderKind.partial) ...[
            Gaps.h12,
            Card(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.subscriptionPartialExpiringSoon(expiryReminder!.days),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Gaps.h4,
                    Text(loc.subscriptionPartialExpiryImpact),
                    Gaps.h8,
                    for (final entry
                        in expiryReminder.stage.remainingQuotas.entries.where(
                          (entry) =>
                              entry.key != 'answer_history_days' &&
                              showStorageResource(entry.key),
                        ))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                subscriptionResourceLabel(loc, entry.key),
                              ),
                            ),
                            Text(
                              subscriptionQuotaValue(
                                loc,
                                entry.key,
                                entry.value,
                                zeroMeansNotLimited:
                                    currentStoragePlan == 'local' &&
                                    localQuotaIsUnlimited(
                                      entry.key,
                                      entry.value,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (graceLabel != null && overages.isNotEmpty) ...[
            Gaps.h12,
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      loc.subscriptionDowngradeWarning(graceLabel),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Gaps.h8,
                    for (final usage in overages)
                      Text(
                        loc.subscriptionOverageItem(
                          subscriptionResourceLabel(loc, usage.resource),
                          usage.used,
                          usage.quota,
                          usage.used - usage.quota,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Gaps.h12,
            const SubscriptionDataCleanup(),
          ],
          Gaps.h16,
          if (displayedUsage.values.any(
            (usage) => showStorageResource(usage.resource),
          )) ...[
            Gaps.h16,
            Text(
              loc.subscriptionActualQuotaTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Gaps.h8,
            Card(
              child: Column(
                children: displayedUsage.values
                    .where((usage) => showStorageResource(usage.resource))
                    .map((usage) {
                      final label = subscriptionResourceLabel(
                        loc,
                        usage.resource,
                      );
                      final used = usage.resource == 'image_bytes'
                          ? '${formatSubscriptionNumber(loc, usage.used / 1024 / 1024, fractionDigits: 1)} MB'
                          : formatSubscriptionNumber(loc, usage.used);
                      final quota = usage.resource == 'image_bytes'
                          ? '${formatSubscriptionNumber(loc, usage.quota / 1024 / 1024)} MB'
                          : formatSubscriptionNumber(loc, usage.quota);
                      return ListTile(
                        dense: true,
                        leading: usage.isUnlimited
                            ? const Icon(Icons.all_inclusive)
                            : null,
                        title: Text(label),
                        trailing: Text(
                          usage.isUnlimited
                              ? '$used / ${loc.quotaNotLimited}'
                              : '$used / $quota',
                        ),
                      );
                    })
                    .toList(),
              ),
            ),
          ],
          if (localCloudSubmissions.isNotEmpty) ...[
            Gaps.h16,
            Text(
              loc.subscriptionCloudSubmissionUsage,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Card(
              child: Column(
                children: [
                  for (final usage in localCloudSubmissions)
                    ListTile(
                      dense: true,
                      title: Text(
                        subscriptionResourceLabel(loc, usage.resource),
                      ),
                      trailing: Text(
                        usage.isUnlimited
                            ? loc.quotaNotLimited
                            : loc.subscriptionUsage(usage.used, usage.quota),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (quotaExpiryStages.isNotEmpty) ...[
            Gaps.h16,
            Text(
              loc.subscriptionQuotaScheduleTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Gaps.h8,
            ...quotaExpiryStages.map(
              (stage) => Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.event_busy_outlined),
                  title: Text(
                    loc.subscriptionQuotaAfterExpiry(
                      formatDate(stage.expiresAt)!,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  children: stage.remainingQuotas.entries
                      .where(
                        (entry) =>
                            entry.key != 'answer_history_days' &&
                            showStorageResource(entry.key),
                      )
                      .map((entry) {
                        final value = subscriptionQuotaValue(
                          loc,
                          entry.key,
                          entry.value,
                          zeroMeansNotLimited:
                              currentStoragePlan == 'local' &&
                              localQuotaIsUnlimited(entry.key, entry.value),
                        );
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                subscriptionResourceLabel(loc, entry.key),
                              ),
                            ),
                            Text(value),
                          ],
                        );
                      })
                      .toList(),
                ),
              ),
            ),
            Gaps.h8,
          ],
          FutureBuilder<List<SubscriptionPricingVersion>>(
            future: _pricingVersions,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return WidgetsLoadError(
                  onRetry: () => setState(_reloadPricingVersions),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(child: Text(loc.noData));
              }
              final latestCloud = snapshot.data!
                  .where(
                    (version) =>
                        version.storagePlan == SubscriptionStoragePlan.cloud &&
                        version.quarterlyPriceTwd > 0 &&
                        version.billingCycle == _billingCycle,
                  )
                  .firstOrNull;
              final latestLocal = snapshot.data!
                  .where(
                    (version) =>
                        version.storagePlan == SubscriptionStoragePlan.local &&
                        version.priceTwd > 0 &&
                        version.billingCycle == _billingCycle,
                  )
                  .firstOrNull;
              final cloudCard = latestCloud == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _PaidPricingVersionCard(
                        version: latestCloud,
                        effectiveDate: formatDate(latestCloud.effectiveAt)!,
                        canUsePoints: canUsePoints,
                        canUseGame: canUseGame,
                      ),
                    );
              final localCard = latestLocal == null
                  ? null
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _PaidPricingVersionCard(
                        version: latestLocal,
                        effectiveDate: formatDate(latestLocal.effectiveAt)!,
                        canUsePoints: canUsePoints,
                        canUseGame: canUseGame,
                      ),
                    );
              return Column(
                children: (currentStoragePlan == 'local'
                    ? [?localCard, ?cloudCard]
                    : [?cloudCard, ?localCard]),
              );
            },
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final freeCard = _latestFreeCloudVersion == null
                  ? null
                  : _PlanCard(
                      title: loc.subscriptionFreeName,
                      price: loc.subscriptionFreePrice,
                      features: subscriptionVersionFeatures(
                        loc,
                        _latestFreeCloudVersion!,
                        canUsePoints: canUsePoints,
                        canUseGame: canUseGame,
                      ),
                      selected:
                          !auth.isSysAdmin &&
                          !hasCurrentPaidPlan &&
                          !localStorageSelected,
                    );
              final localFreeCard = _latestFreeLocalVersion == null
                  ? null
                  : _PlanCard(
                      title: loc.subscriptionLocalFreeName,
                      price: loc.subscriptionFreePrice,
                      features: [
                        ...subscriptionVersionFeatures(
                          loc,
                          _latestFreeLocalVersion!,
                          canUsePoints: canUsePoints,
                          canUseGame: canUseGame,
                        ),
                        loc.dataStorageLocalWarning,
                      ],
                      selected:
                          localStorageSelected &&
                          !auth.isSysAdmin &&
                          !hasCurrentPaidPlan &&
                          auth.hasLocalFreePlan,
                    );
              final cloudPlusCard = _latestCloudVersion == null
                  ? null
                  : _PlanCard(
                      title: loc.subscriptionCloudVersionName(
                        _latestCloudVersion!.name,
                      ),
                      price: billingPriceLabel(
                        loc,
                        _latestCloudVersion!.priceTwd,
                        _latestCloudVersion!.billingCycle,
                      ),
                      features: subscriptionVersionFeatures(
                        loc,
                        _latestCloudVersion!,
                        canUsePoints: canUsePoints,
                        canUseGame: canUseGame,
                      ),
                      selected:
                          !auth.isSysAdmin &&
                          hasCurrentPaidPlan &&
                          !localStorageSelected,
                      highlighted: true,
                    );
              final localPlusCard = _latestLocalVersion == null
                  ? null
                  : _PlanCard(
                      title: loc.subscriptionLocalVersionName(
                        _latestLocalVersion!.name,
                      ),
                      price: billingPriceLabel(
                        loc,
                        _latestLocalVersion!.priceTwd,
                        _latestLocalVersion!.billingCycle,
                      ),
                      features: subscriptionVersionFeatures(
                        loc,
                        _latestLocalVersion!,
                        canUsePoints: canUsePoints,
                        canUseGame: canUseGame,
                      ),
                      selected:
                          !auth.isSysAdmin &&
                          localStorageSelected &&
                          hasCurrentPaidPlan,
                    );
              final currentCard = hasCurrentPaidPlan
                  ? (localStorageSelected ? localPlusCard : cloudPlusCard)
                  : localStorageSelected
                  ? localFreeCard
                  : freeCard;
              final remainingCards =
                  <Widget?>[
                    freeCard,
                    cloudPlusCard,
                    localFreeCard,
                    localPlusCard,
                  ].whereType<Widget>().where(
                    (card) => !identical(card, currentCard),
                  );
              final cards = <Widget>[?currentCard, ...remainingCards];
              if (cards.isEmpty) return const SizedBox.shrink();
              if (constraints.maxWidth >= 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      if (i > 0) Gaps.w16,
                      Expanded(child: cards[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) Gaps.h12,
                    cards[i],
                  ],
                ],
              );
            },
          ),
          Gaps.h16,
          FilledButton.icon(
            onPressed: null,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: AdaptiveButtonLabel(loc.subscriptionPurchaseComingSoon),
          ),
          Gaps.h8,
          Text(
            loc.subscriptionPurchaseExplanation,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (auth.isSysAdmin) ...[
            Gaps.h24,
            const Divider(),
            Gaps.h8,
            const AdminQuotaFreePeriod(),
            Gaps.h16,
            AdminPricingVersionEditor(onSaved: _reloadPricingVersions),
            Gaps.h16,
            AdminSubscriptionEditor(
              key: ValueKey(_adminSubscriptionEditorRevision),
              onSaved: () => auth.refreshSubscriptionUsage(),
            ),
            Gaps.h16,
            const AdminVendorPricing(),
          ],
        ],
      ),
    );
  }
}

class _PaidPricingVersionCard extends StatelessWidget {
  const _PaidPricingVersionCard({
    required this.version,
    required this.effectiveDate,
    required this.canUsePoints,
    required this.canUseGame,
  });

  final SubscriptionPricingVersion version;
  final String effectiveDate;
  final bool canUsePoints;
  final bool canUseGame;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              version.storagePlan == SubscriptionStoragePlan.local
                  ? loc.subscriptionNextLocalVersionName(version.name)
                  : loc.subscriptionNextCloudVersionName(version.name),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Gaps.h4,
            Text(
              '${version.name} · $effectiveDate · ${billingPriceLabel(loc, version.priceTwd, version.billingCycle)}',
            ),
            const Divider(height: 24),
            for (final feature in subscriptionVersionFeatures(
              loc,
              version,
              canUsePoints: canUsePoints,
              canUseGame: canUseGame,
            ))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(feature),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.features,
    required this.selected,
    this.highlighted = false,
  });

  final String title;
  final String price;
  final List<String> features;
  final bool selected;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: highlighted ? colors.primaryContainer : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: selected
            ? BorderSide(color: colors.primary, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (selected) Icon(Icons.check_circle, color: colors.primary),
              ],
            ),
            Gaps.h4,
            Text(price, style: Theme.of(context).textTheme.headlineSmall),
            Gaps.h12,
            ...features.map(
              (feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check, size: 20),
                    Gaps.w8,
                    Expanded(child: Text(feature)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
