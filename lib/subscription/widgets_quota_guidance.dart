import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/page_subscription_plans.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/subscription/subscription_constants.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

String? cloudQuotaResource(Object? error) {
  if (error == null) return null;
  final limit = error is SubscriptionLimitException
      ? error
      : SubscriptionLimitException.tryParse(error);
  return limit != null && !limit.plusRequired ? limit.resource : null;
}

bool supportsQuotaDateCleanup(String resource) => const {
  SubscriptionResource.calendarEvents,
  SubscriptionResource.memoryTrace,
  SubscriptionResource.accountingDetail,
  SubscriptionResource.pointRecordDetail,
  SubscriptionResource.imageBytes,
}.contains(resource);

Future<void> openQuotaHelpPage(
  BuildContext context, {
  required bool plans,
}) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) => WidgetsPersonalDataRouteScope(
        child: plans
            ? const PageSubscriptionPlans()
            : Scaffold(
                appBar: AppBar(
                  title: Text(AppLocalizations.of(context)!.dataCleanupTitle),
                ),
                body: ListView(
                  padding: const EdgeInsets.all(16),
                  children: const [SubscriptionDataCleanup(dateOnly: true)],
                ),
              ),
      ),
    ),
  );
}

class QuotaHelpActions extends StatelessWidget {
  const QuotaHelpActions({super.key, required this.resource});
  final String resource;

  @override
  Widget build(BuildContext context) {
    if (context.read<ControllerAuth?>() == null) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 8,
      children: [
        TextButton(
          onPressed: () => openQuotaHelpPage(context, plans: true),
          child: Text(loc.subscriptionPlansTitle),
        ),
        if (supportsQuotaDateCleanup(resource))
          TextButton(
            onPressed: () => openQuotaHelpPage(context, plans: false),
            child: Text(loc.dataCleanupByDate),
          ),
      ],
    );
  }
}

/// Returns false for non-quota errors so the caller can display its usual
/// validation or network feedback without suggesting an upgrade.
Future<bool> showCloudQuotaGuidance(
  BuildContext context, {
  required String message,
  required String? resource,
}) async {
  if (resource == null || !context.mounted) return false;
  final auth = context.read<ControllerAuth?>();
  if (auth == null) return false;
  final loc = AppLocalizations.of(context)!;
  final scope = capturePersonalDataRouteScope(auth);
  if (!scope.isCurrent()) return true;
  final plans = await showDialog<bool>(
    context: context,
    builder: (context) => WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: AlertDialog(
        title: Text(loc.subscriptionPlansTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(loc.close),
          ),
          if (supportsQuotaDateCleanup(resource))
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(loc.dataCleanupByDate),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(loc.subscriptionPlansTitle),
          ),
        ],
      ),
    ),
  );
  if (plans != null && context.mounted && scope.isCurrent()) {
    await openQuotaHelpPage(context, plans: plans);
  }
  return true;
}
