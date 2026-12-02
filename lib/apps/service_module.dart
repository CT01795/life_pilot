import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/repository_session_reads.dart';

/// A bounded, session-bound result shared only by consumers of one verified
/// login. Failed reads and forced refreshes never reuse an older result.
class ModuleGrantVerification {
  ModuleGrantVerification(this.owner, this.isCurrent)
    : _endsAt = DateTime.now().add(const Duration(seconds: 20));

  final String owner;
  final bool Function() isCurrent;
  final DateTime _endsAt;
  bool _invalidated = false;
  Future<Map<String, DateTime?>>? _snapshot;
  bool accepts(String account) =>
      !_invalidated &&
      owner == normalizeText(account) &&
      isCurrent() &&
      DateTime.now().isBefore(_endsAt);
  void invalidate() {
    _invalidated = true;
  }

  Future<Map<String, DateTime?>> read(
    String account,
    Future<Map<String, DateTime?>> Function() fetch,
  ) async {
    if (!accepts(account)) return fetch();
    final operation = _snapshot ??= fetch();
    try {
      final grants = await operation;
      if (_invalidated || !isCurrent()) {
        throw StateError('Module verification changed');
      }
      return grants;
    } catch (_) {
      if (identical(_snapshot, operation)) _snapshot = null;
      rethrow;
    }
  }
}

class ServiceModule {
  ServiceModule();

  Future<Map<String, DateTime?>> loadOfflineGrants(
    String account, {
    ModuleGrantVerification? verification,
  }) async {
    final grants =
        await (verification?.read(account, () => _activeGrants(account)) ??
            _activeGrants(account));
    return Map.unmodifiable({
      for (final key in const ['pointsRecord', 'game'])
        if (grants.containsKey(key)) key: grants[key],
    });
  }

  Future<List<String>> loadModulesFromServer(
    String account, {
    bool force = false,
  }) async =>
      List.unmodifiable((await _activeGrants(account, force: force)).keys);

  Future<List<String>> loadVerifiedMenu(
    String account,
    ModuleGrantVerification verification,
  ) async {
    final grants = await verification.read(
      account,
      () => _activeGrants(account),
    );
    final now = DateTime.now();
    return List.unmodifiable([
      for (final entry in grants.entries)
        if (entry.value?.isAfter(now) ?? true) entry.key,
    ]);
  }

  Future<Map<String, DateTime?>> _activeGrants(
    String account, {
    bool force = false,
  }) {
    final owner = normalizeText(account);
    // Force remains isolated from reads that started before a manual refresh.
    return RepositorySessionReads(supabase).read(
      'modules',
      ('own', owner, force),
      () async {
        try {
          final now = DateTime.now().toUtc();
          final response = await supabase
              .from(TableNames.userModule)
              .select('module_key,stop_at')
              .eq(Fields.account, owner)
              .eq('enabled', true)
              .or('stop_at.is.null,stop_at.gt.${now.toIso8601String()}');
          return Map<String, DateTime?>.unmodifiable({
            for (final row in response)
              if (parseStringValue(row['module_key']).isNotEmpty &&
                  (row['stop_at'] == null ||
                      DateTime.tryParse(
                            '${row['stop_at']}',
                          )?.isAfter(DateTime.now()) ==
                          true))
                row['module_key'] as String: DateTime.tryParse(
                  '${row['stop_at'] ?? ''}',
                ),
          });
        } catch (error, stackTrace) {
          logger.e(
            'Could not load module grants',
            error: error,
            stackTrace: stackTrace,
          );
          rethrow;
        }
      },
    );
  }

  Future<List<String>> loadUserModulesAsAdmin(String account) async {
    return RepositorySessionReads(supabase).read('modules', (
      'admin',
      normalizeText(account),
    ), () => _loadUserModulesAsAdmin(account));
  }

  Future<List<String>> _loadUserModulesAsAdmin(String account) async {
    final response = await supabase.rpc(
      'admin_get_user_modules',
      params: {'p_email': normalizeText(account)},
    );
    return List<String>.unmodifiable(
      (response as List)
          .map((row) => parseOptionalStringValue((row as Map)['module_key']))
          .whereType<String>()
          .toList(growable: false),
    );
  }

  Future<void> saveUserModulesAsAdmin({
    required String account,
    required Iterable<String> moduleKeys,
  }) async {
    final client = supabase;
    final reads = RepositorySessionReads(client);
    reads.invalidate('modules');
    try {
      await client.rpc(
        'admin_set_user_modules',
        params: {
          'p_email': normalizeText(account),
          'p_module_keys': moduleKeys.toList(growable: false),
        },
      );
    } finally {
      reads.invalidate('modules');
    }
  }
}
