import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/subscription/subscription_constants.dart';

String formatSubscriptionNumber(
  AppLocalizations loc,
  num value, {
  int fractionDigits = 0,
}) => NumberFormat.decimalPatternDigits(
  locale: loc.localeName,
  decimalDigits: fractionDigits,
).format(value);

String subscriptionResourceLabel(AppLocalizations loc, String resource) =>
    switch (resource) {
      SubscriptionResource.calendarEvents => loc.personalEvent,
      SubscriptionResource.recommendedEvents => loc.activeEventSubmissions,
      SubscriptionResource.recommendedAttractions => loc.activePlaceSubmissions,
      SubscriptionResource.accountingDetail => loc.accountRecords,
      SubscriptionResource.pointRecordDetail => loc.pointsRecord,
      SubscriptionResource.memoryTrace => loc.memoryTrace,
      SubscriptionResource.gameQuestions => loc.game,
      SubscriptionResource.calendarShares => loc.calendarSharing,
      SubscriptionResource.imageBytes => loc.subscriptionImageStorage,
      _ => resource,
    };

String subscriptionQuotaValue(
  AppLocalizations loc,
  String resource,
  int value, {
  bool zeroMeansNotLimited = false,
}) {
  if (zeroMeansNotLimited && value == 0) return loc.quotaNotLimited;
  return resource == SubscriptionResource.imageBytes
      ? '${formatSubscriptionNumber(loc, value ~/ 1024 ~/ 1024)} MB'
      : formatSubscriptionNumber(loc, value);
}

bool localQuotaIsUnlimited(String resource, int value) =>
    value == 0 && SubscriptionResource.isLocalRecordQuota(resource);

List<String> subscriptionVersionFeatures(
  AppLocalizations loc,
  SubscriptionPricingVersion version, {
  required bool canUsePoints,
  required bool canUseGame,
}) {
  if (version.storagePlan == SubscriptionStoragePlan.local) {
    final isFree = version.priceTwd == 0;
    return [
      if (isFree)
        loc.subscriptionLocalFreeFeature
      else ...[
        loc.subscriptionLocalPaidExpiryFallback,
        loc.subscriptionLocalPaidFeature,
      ],
      loc.localImagesDeviceOnly,
      loc.subscriptionLocalNoCalendarSharing,
      loc.cloudSubmissionExplanation,
      loc.localFreeCloudSubmissionExplanation,
      if (canUseGame) loc.subscriptionLocalAnswerHistory,
    ];
  }
  return [
    canUsePoints ? loc.coreQuotaExplanation : loc.coreQuotaWithoutPoints,
    loc.cloudPlanSubmissionQuotaExplanation,
    for (final entry in version.quotas.entries)
      if (entry.key != SubscriptionResource.answerHistoryDays &&
          shouldShowSubscriptionResource(
            entry.key,
            canUsePoints: canUsePoints,
            canUseGame: canUseGame,
          ))
        '${subscriptionResourceLabel(loc, entry.key)}：${subscriptionQuotaValue(loc, entry.key, entry.value)}',
    if (canUseGame)
      (version.quotas['answer_history_days'] ?? 0) == 0
          ? loc.answerHistoryNotRetained
          : '${loc.cloudAnswerRetention}：${formatSubscriptionNumber(loc, version.quotas['answer_history_days'] ?? 0)}',
  ];
}
