import 'package:life_pilot/pages/home/model/dashboard/dashboard_bootstrap.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';

/// Test-only adapter for fakes that control the two recommendation sections.
mixin DashboardRecommendationTestMixin on DashboardRepository {
  Future<DashboardSetting> loadDashboardSetting({required String account}) =>
      throw UnimplementedError('Fake dashboard settings');

  @override
  Future<DashboardBootstrap> loadDashboardBootstrap({
    required String account,
  }) async =>
      DashboardBootstrap(setting: await loadDashboardSetting(account: account));
}
