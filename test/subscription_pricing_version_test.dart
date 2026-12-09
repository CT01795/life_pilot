import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/subscription/subscription_quota_presentation.dart';

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    for (final price in [0, 129]) {
      test(
        '${locale.languageCode}: sharing is a cloud feature at price $price',
        () {
          final loc = lookupAppLocalizations(Locale(locale.languageCode));
          List<String> features(String storage) => subscriptionVersionFeatures(
            loc,
            SubscriptionPricingVersion.fromJson({
              'storage_plan': storage,
              'quarterly_price_twd': price,
              'effective_at': '2026-10-01T00:00:00Z',
              'calendar_share_quota': 5,
              'recommended_event_quota': 7,
            }),
            canUsePoints: true,
            canUseGame: true,
          );
          final local = features('local');
          final cloud = features('cloud');
          final sharingQuota = '${loc.calendarSharing}：5';
          expect(local, contains(loc.subscriptionLocalNoCalendarSharing));
          expect(local, isNot(contains(sharingQuota)));
          expect(local, contains(loc.localFreeCloudSubmissionExplanation));
          expect(local, isNot(contains('${loc.activeEventSubmissions}：7')));
          expect(local.contains(loc.subscriptionLocalPaidFeature), price != 0);
          expect(local.contains(loc.subscriptionLocalFreeFeature), price == 0);
          expect(cloud, contains(sharingQuota));
          expect(cloud, contains(loc.answerHistoryNotRetained));
        },
      );
    }
  }
  group('SubscriptionPricingVersion', () {
    test('cloud plan includes recommendation submission quotas', () {
      final version = SubscriptionPricingVersion.fromJson({
        'id': 'cloud-plan',
        'version_name': 'Cloud 2026-Q4',
        'storage_plan': 'cloud',
        'effective_at': '2026-10-01T00:00:00Z',
        'quarterly_price_twd': 129,
        'calendar_quota': 300,
        'accounting_quota': 300,
        'point_quota': 300,
        'memory_quota': 300,
        'game_question_quota': 500,
        'calendar_share_quota': 5,
        'recommended_event_quota': 42,
        'recommended_attraction_quota': 13,
        'image_megabytes': 17,
        'answer_history_days': 365,
      });

      expect(version.quotas['recommended_events'], 42);
      expect(version.quotas['recommended_attractions'], 13);
      expect(version.quotas['image_bytes'], 17 * 1024 * 1024);
    });

    test('local plan preserves recommendation submission quotas', () {
      final version = SubscriptionPricingVersion.fromJson({
        'id': 'local-plan',
        'version_name': 'Local 2026-Q4',
        'storage_plan': 'local',
        'effective_at': '2026-10-01T00:00:00Z',
        'quarterly_price_twd': 129,
        'recommended_event_quota': 5,
        'recommended_attraction_quota': 2,
      });

      expect(version.quotas['recommended_events'], 5);
      expect(version.quotas['recommended_attractions'], 2);
    });

    test('free cloud plan reads recommendation quotas from its version', () {
      final version = SubscriptionPricingVersion.fromJson({
        'id': 'free-cloud-plan',
        'version_name': 'Cloud Free',
        'storage_plan': 'cloud',
        'effective_at': '2026-10-01T00:00:00Z',
        'quarterly_price_twd': 0,
        'recommended_event_quota': 7,
        'recommended_attraction_quota': 3,
      });

      expect(version.quotas['recommended_events'], 7);
      expect(version.quotas['recommended_attractions'], 3);
    });
  });
}
