import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/service/service_timezone.dart';
import 'package:timezone/timezone.dart' as tz;

class RepositoryPersonalDateCleanup {
  const RepositoryPersonalDateCleanup({this.store});
  final LocalDataStore? store;

  Future<PersonalDateCleanupPreview> runOffline({
    required OfflineProfile profile,
    required DateTime cutoff,
    required Set<PersonalCleanupModule> modules,
    required void Function() ensureCurrent,
    String? confirmedToken,
  }) => (store ?? LocalDataStore.instance).cleanupPersonalBefore(
    owner: profile.account,
    cutoff: cutoff,
    modules: modules,
    ensureCurrent: ensureCurrent,
    offlineProfile: profile,
    confirmedToken: confirmedToken,
  );

  Future<PersonalDateCleanupPreview> run({
    required String owner,
    required DataStorageLocation storage,
    required DateTime cutoff,
    required Set<PersonalCleanupModule> modules,
    required void Function() ensureCurrent,
    String? confirmedToken,
  }) async {
    final selected = Set<PersonalCleanupModule>.unmodifiable(modules);
    if (selected.isEmpty) throw ArgumentError('Select cleanup modules');
    final day = DateTime(cutoff.year, cutoff.month, cutoff.day);
    if (day.isAfter(DateTime.now())) throw ArgumentError('Invalid cutoff');
    ensureCurrent();
    if (storage == DataStorageLocation.local) {
      return (store ?? LocalDataStore.instance).cleanupPersonalBefore(
        owner: owner,
        cutoff: day,
        modules: selected,
        ensureCurrent: ensureCurrent,
        confirmedToken: confirmedToken,
      );
    }
    final client = supabase;
    final user = client.auth.currentUser;
    void guard() {
      ensureCurrent();
      if (user == null ||
          user.email?.trim().toLowerCase() != owner.trim().toLowerCase() ||
          client.auth.currentUser?.id != user.id) {
        throw StateError('Personal cleanup account changed');
      }
    }

    guard();
    final zone = await ServiceTimezone().setTimezoneFromDevice();
    if (tz.TZDateTime(
          tz.getLocation(zone),
          day.year,
          day.month,
          day.day,
        ).millisecondsSinceEpoch !=
        day.millisecondsSinceEpoch) {
      throw StateError('Cannot verify cleanup timezone');
    }
    guard();
    final json = await client.rpc(
      'my_personal_date_cleanup_v2',
      params: {
        'p_before': day.toIso8601String().split('T').first,
        'p_timezone': zone,
        'p_modules': selected.map((module) => module.name).toList(),
        'p_confirmed_token': confirmedToken,
      },
    );
    guard();
    return PersonalDateCleanupPreview.fromJson(json as Map);
  }
}
