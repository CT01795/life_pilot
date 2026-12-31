import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/auth/service_auth.dart';
import 'package:life_pilot/auth/auth_session_sync.dart';
import 'package:life_pilot/utils/const.dart';
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/subscription/model_subscription_usage.dart';
import 'package:life_pilot/subscription/model_quota_free_period.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/service_subscription.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/auth/auth_session_guard.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:http/http.dart' as http;
import 'package:life_pilot/apps/config_app.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/auth/model_private_feature_access.dart';
import 'package:life_pilot/auth/repository_private_feature_access.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/auth/offline_network_boundary.dart';

enum AccountValidationResult { valid, unavailable, signedOut }

class ControllerAuth extends SafeChangeNotifier {
  ControllerCalendar? controllerCalendar;
  final ControllerDashboard? dashboardController;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String?>? _externalAuthAccountSubscription;
  StreamSubscription<void>? _passwordRecoveryLinkSubscription;
  StreamSubscription<AuthSessionFailure>? _invalidSessionSubscription;
  Timer? _quotaFreePeriodTimer;
  Timer? _accountValidationTimer;
  DateTime? _lastAccountValidationAt;
  AccountValidationResult? _lastAccountValidationResult;
  bool get accountVerificationBlocked =>
      _lastAccountValidationResult != AccountValidationResult.valid;
  bool get accountVerificationFailed =>
      _lastAccountValidationResult == AccountValidationResult.unavailable;
  Future<AccountValidationResult>? _accountValidationInFlight;
  Future<AccountValidationResult>? _queuedAccountValidation;
  int _accountValidationScope = 0;
  int _subscriptionRequest = 0;
  Future<void>? _fullSubscriptionRefresh;
  final _subscriptionUsageReads = <String, Object>{};
  static const _focusedUsageResources = <String, List<String>>{
    'calendar_events': [TableNames.calendarEvents],
    'memory_trace': [TableNames.memoryTrace],
    'accounting_detail': [TableNames.accountingDetail],
    'point_record_detail': [TableNames.pointRecordDetail],
    'game_questions': [
      'game_grammar',
      'game_sentence',
      'game_translation',
      TableNames.gameSocialScenarios,
    ],
  };
  int _loginStateRevision = 0;
  int _accountScopeRevision = 0;
  int get accountScopeRevision => _accountScopeRevision;
  bool _storageSetupGuideEligible = false;

  bool get storageSetupGuideEligible =>
      _storageSetupGuideEligible &&
      isLoggedIn &&
      !isAnonymous &&
      !accountVerificationBlocked;

  Future<bool> shouldShowStorageSetupGuide() async {
    final account = _currentAccount;
    final scope = _accountScopeRevision;
    if (!storageSetupGuideEligible || account == null) return false;
    final seen = await _localStore.hasSeenStorageSetupGuide(account);
    return !seen && storageSetupGuideEligible && scope == _accountScopeRevision;
  }

  Future<void> dismissStorageSetupGuide() async {
    final account = _currentAccount;
    if (!storageSetupGuideEligible || account == null) return;
    await _localStore.markStorageSetupGuideSeen(account);
  }

  int _storageChangeRevision = 0;
  bool _calendarStartupPending = false;
  Future<void>? _invalidAccountSignOutInFlight;
  final LocalDataStore _localStore;
  ControllerAuth({
    this.controllerCalendar,
    this.dashboardController,
    LocalDataStore? localStore,
  }) : _localStore = localStore ?? LocalDataStore.instance {
    offline = ControllerOfflineAccess(RepositoryOfflineProfiles(_localStore))
      ..verify = _verifyOfflineAccess
      ..addListener(_offlineStateChanged);
  }

  late final ControllerOfflineAccess offline;
  bool _manualLoginRequired = false;
  bool get isOfflineUnlocked => offline.active != null;

  bool get canConfigureOfflinePin =>
      !isOfflineUnlocked &&
      _isLoggedIn &&
      !_isAnonymous &&
      !isVendor &&
      _accountType == 'personal' &&
      !accountVerificationBlocked;

  bool get canEnrollOffline =>
      canConfigureOfflinePin &&
      storesNewDataLocally &&
      !subscriptionConfigurationMissing &&
      (hasLocalFreePlan || hasActiveLocalSubscription);

  bool get _canUseOfflineHandbook =>
      canOpenFamilyHandbook &&
      isSysAdmin &&
      FamilyHandbookAccess.matchesAccount(currentAccount);

  bool get canUseOfflinePin =>
      canEnrollOffline || (canConfigureOfflinePin && _canUseOfflineHandbook);

  DateTime? _offlinePinExpiry() =>
      !canEnrollOffline && _canUseOfflineHandbook ? null : _offlinePlanEnd();

  Future<void> enrollOffline(String pin) async {
    final user = supabase.auth.currentUser;
    final actor = _currentAccount;
    if (!canConfigureOfflinePin ||
        user == null ||
        actor == null ||
        normalizeText(user.email) != normalizeText(actor)) {
      throw StateError('offline_not_eligible');
    }
    final scope = _accountValidationScope;
    final storageRevision = _storageChangeRevision;
    bool isCurrent() =>
        canConfigureOfflinePin &&
        !notifierDisposed &&
        scope == _accountValidationScope &&
        storageRevision == _storageChangeRevision &&
        supabase.auth.currentUser?.id == user.id;
    if (await validateCurrentAccount(force: true) !=
            AccountValidationResult.valid ||
        !isCurrent()) {
      throw StateError('offline_online_verification_required');
    }
    await refreshSubscriptionUsage(notify: false);
    if (!isCurrent()) throw StateError('offline_not_eligible');
    final eligible = canUseOfflinePin;
    final grants = eligible
        ? await _loadOfflineGrants(actor)
        : <String, DateTime?>{};
    if (!isCurrent() || eligible != canUseOfflinePin) {
      throw StateError('offline_not_eligible');
    }
    await offline.profiles.enroll(
      account: normalizeText(actor),
      userId: user.id,
      pin: pin,
      eligible: eligible,
      modules: grants,
      planEnd: _offlinePinExpiry(),
      isCurrent: isCurrent,
    );
  }

  Future<Map<String, DateTime?>> _loadOfflineGrants(String actor) async =>
      isSysAdmin
      ? {
          if (_canUseOfflineHandbook) OfflineProfile.familyHandbook: null,
          if (canEnrollOffline) ...{
            'pointsRecord': null,
            'game': null,
          } else if (_canUseOfflineHandbook)
            OfflineProfile.familyHandbookOnly: null,
        }
      : ServiceModule().loadOfflineGrants(
          actor,
          verification: moduleGrantVerification,
        );

  ModuleGrantVerification? _moduleGrantVerification;
  ModuleGrantVerification? get moduleGrantVerification =>
      _moduleGrantVerification;
  void invalidateModuleGrantVerification() {
    _moduleGrantVerification?.invalidate();
    _moduleGrantVerification = null;
  }

  Future<void> _renewOfflineAccess(
    String owner,
    String userId, {
    required bool Function() isCurrent,
  }) async {
    final email = normalizeText(owner);
    if (await offline.profiles.store.offlineProfileRow(email) == null ||
        !isCurrent()) {
      return;
    }
    final eligible = canUseOfflinePin;
    final grants = eligible
        ? await _loadOfflineGrants(email)
        : <String, DateTime?>{};
    if (!isCurrent() || eligible != canUseOfflinePin) return;
    await offline.profiles.renew(
      email,
      userId,
      eligible: eligible,
      planEnd: _offlinePinExpiry(),
      isCurrent: isCurrent,
      modules: grants,
    );
  }

  DateTime? _offlinePlanEnd() {
    if (hasLocalFreePlan) return null;
    var ends = _subscription.storagePlan == 'local'
        ? _subscription.currentPeriodEnd
        : null;
    for (final entitlement in _subscription.entitlements) {
      if (entitlement.storagePlan == 'local' &&
          (ends == null || entitlement.endsAt.isAfter(ends))) {
        ends = entitlement.endsAt;
      }
    }
    return ends;
  }

  void _offlineStateChanged() {
    OfflineNetworkBoundary.active = isOfflineUnlocked;
    _manualLoginRequired = true;
    _handleSignedOut();
    AppNavigator.returnToRoot();
    notifyListeners();
  }

  Future<OfflineRecheck> _verifyOfflineAccess(OfflineProfile profile) async {
    try {
      final user = supabase.auth.currentUser;
      if (user?.id != profile.userId ||
          normalizeText(user?.email) != profile.account) {
        // We cannot authenticate a different device profile using this session.
        // Only check reachability; a fresh password is required to go online.
        final response = await http
            .get(
              Uri.parse('${SupabaseConfig.url}/auth/v1/health'),
              headers: {'apikey': SupabaseConfig.anonKey},
            )
            .timeout(const Duration(seconds: 5));
        return response.statusCode == 200
            ? OfflineRecheck.signInRequired
            : OfflineRecheck.unavailable;
      }
      if (supabase.auth.currentSession?.isExpired == true) {
        await supabase.auth.refreshSession().timeout(
          const Duration(seconds: 7),
        );
      }
      final remote = await supabase.auth.getUser().timeout(
        const Duration(seconds: 7),
      );
      if (supabase.auth.currentUser?.id != profile.userId) {
        return OfflineRecheck.signInRequired;
      }
      if (remote.user == null) return OfflineRecheck.signInRequired;
      if (remote.user!.id != profile.userId ||
          normalizeText(remote.user!.email) != profile.account) {
        return OfflineRecheck.revoked;
      }
      final disabled = await supabase
          .rpc('is_my_life_pilot_account_disabled')
          .timeout(const Duration(seconds: 7));
      if (supabase.auth.currentUser?.id != profile.userId) {
        return OfflineRecheck.signInRequired;
      }
      return disabled == true
          ? OfflineRecheck.revoked
          : disabled == false
          ? OfflineRecheck.verified
          : OfflineRecheck.unavailable;
    } on AuthException catch (error) {
      if (_isRevokedRemoteAccount(error)) return OfflineRecheck.revoked;
      return _isInvalidRemoteAccount(error)
          ? OfflineRecheck.signInRequired
          : OfflineRecheck.unavailable;
    } on PostgrestException catch (error) {
      return error.code == 'PT401' && error.message == 'user_banned'
          ? OfflineRecheck.revoked
          : OfflineRecheck.unavailable;
    } catch (_) {
      return OfflineRecheck.unavailable;
    }
  }

  Future<void> switchOnlineAccount() async {
    if (!canUseOfflinePin) {
      throw StateError('offline_online_verification_required');
    }
    await supabase.auth.signOut(scope: SignOutScope.local);
    _manualLoginRequired = true;
    _handleSignedOut();
  }

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _listenAuthState();
    _listenExternalAuthAccount();
    _invalidSessionSubscription = AuthSessionGuard.failures.listen((failure) {
      if (!_isLoggedIn || _isAnonymous) return;
      logger.w(
        'Authentication failure reported by ${failure.source} '
        '(HTTP ${failure.statusCode}, code ${failure.code}).',
      );
      unawaited(
        _signOutInvalidAccount(
          revokeOffline:
              failure.code == 'user_banned' || failure.code == 'user_not_found',
        ),
      );
    });
    _passwordRecoveryLinkSubscription = ServiceAuth.passwordRecoveryLinks
        .listen((_) {
          ServiceAuth.consumePasswordRecoveryLink();
          _update(() => _currentPage = AuthPage.resetPassword);
        });
    if (ServiceAuth.consumePasswordRecoveryLink()) {
      _currentPage = AuthPage.resetPassword;
    }
  }

  void _listenAuthState() {
    _authSubscription = supabase.auth.onAuthStateChange.listen((data) async {
      logger.i('Auth Event: ${data.event}');
      logger.i('Recovery User Present: ${data.session?.user != null}');
      logger.i('Current User Present: ${supabase.auth.currentUser != null}');
      if (data.event == AuthChangeEvent.passwordRecovery) {
        // A recovery link may be opened while another account is still shown
        // in this tab. Synchronize the recovered session first so no data from
        // the previous account remains behind the reset-password page.
        await checkLoginStatus();
        _update(() {
          _currentPage = AuthPage.resetPassword;
        });
      } else if (data.event == AuthChangeEvent.signedOut) {
        _handleSignedOut();
      }
    });
  }

  void _listenExternalAuthAccount() {
    _externalAuthAccountSubscription = externalAuthAccountChanges.listen((
      account,
    ) {
      if (!_isLoggedIn) return;
      if (account != null && account.isEmpty) return;
      final current = _currentAccount?.toLowerCase();
      if (account != null && account == current) return;
      logger.i('Session account changed in another browser tab.');
      _handleSignedOut();
    });
  }

  // -------------------- 狀態 --------------------
  bool _isLoading = true;
  bool _isLoggedIn = false;
  bool _isAnonymous = false;
  String? _currentAccount;
  String _accountType = 'personal';
  String _registrationAccountType = 'personal';
  SubscriptionSnapshot _subscription = SubscriptionSnapshot.free;
  bool _quotaFreePeriodActive = false;
  int? _quotaFreePeriodEndingInDays;
  DateTime? _quotaFreePeriodEndsAt;
  DataStorageLocation _preferredStorage = DataStorageLocation.cloud;
  int _personalDataRevision = 0;
  int _focusedCleanupRevision = 0;
  final _cleanupRevisions = <PersonalCleanupModule, int>{};
  AuthPage _currentPage = AuthPage.login;

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  bool get isAnonymous => _isAnonymous;
  String? get currentAccount => _currentAccount;
  String get accountType => _accountType;
  String get registrationAccountType => _registrationAccountType;
  bool get isVendor => !isSysAdmin && _accountType == 'vendor';
  SubscriptionSnapshot get subscription => _subscription;
  bool get subscriptionConfigurationMissing =>
      !isSysAdmin && _subscription.configurationMissing;
  bool get quotaFreePeriodActive => _quotaFreePeriodActive;
  int? get quotaFreePeriodEndingInDays => _quotaFreePeriodEndingInDays;
  DateTime? get quotaFreePeriodEndsAt => _quotaFreePeriodEndsAt;
  bool get isPlus => isSysAdmin || _subscription.isPlus;
  bool get hasActiveLocalSubscription {
    final now = DateTime.now();
    final hasActiveLocalEntitlement = _subscription.entitlements.any(
      (entitlement) =>
          entitlement.storagePlan == 'local' && entitlement.endsAt.isAfter(now),
    );
    final periodEnd = _subscription.currentPeriodEnd;
    final hasActiveLocalPlan =
        _subscription.isPlus &&
        _subscription.storagePlan == 'local' &&
        (periodEnd == null || periodEnd.isAfter(now));
    return hasActiveLocalPlan || hasActiveLocalEntitlement;
  }

  bool get hasLocalFreePlan =>
      _accountType != 'vendor' && _subscription.localFreeVersionName != null;

  bool get canUseLocalStorage =>
      isSysAdmin ||
      _quotaFreePeriodActive ||
      hasActiveLocalSubscription ||
      hasLocalFreePlan;

  void _syncLocalCreatePermission() {
    final account = _currentAccount;
    if (account == null) return;
    final localConfigured =
        !subscriptionConfigurationMissing || hasActiveLocalSubscription;
    _localStore.setCreateAllowed(
      account,
      localConfigured && canUseLocalStorage,
    );
    _localStore.setDeleteAllowed(account, localConfigured);
    _localStore.setWriteCheck(account, () => canUseLocalStorage);
  }

  DataStorageLocation get preferredStorage => _preferredStorage;
  bool get storesNewDataLocally =>
      _preferredStorage == DataStorageLocation.local;
  int get personalDataRevision => _personalDataRevision;
  int dateCleanupRevisionFor(PersonalCleanupModule module) =>
      _cleanupRevisions[module] ?? 0;
  int personalDataRevisionFor(PersonalCleanupModule module) =>
      personalDataRevision -
      _focusedCleanupRevision +
      dateCleanupRevisionFor(module);
  bool get isSysAdmin =>
      supabase.auth.currentUser?.appMetadata['role'] == AuthConstants.adminRole;
  PrivateFeatureAccess _privateFeatures = const PrivateFeatureAccess();
  ({int revision, String? userId})? _privateFeatureScope;
  int _privateFeatureRequest = 0;
  ({int revision, String? userId})? _privateFeatureSaveScope;

  ({int revision, String? userId}) get _activePrivateFeatureScope => (
    revision: _accountValidationScope,
    userId: supabase.auth.currentUser?.id,
  );

  PrivateFeatureAccess get privateFeatures =>
      _privateFeatureScope != null &&
          isLoggedIn &&
          !isAnonymous &&
          !isOfflineUnlocked &&
          !accountVerificationBlocked &&
          _privateFeatureScope == _activePrivateFeatureScope
      ? _privateFeatures
      : const PrivateFeatureAccess();

  bool get canOpenFamilyHandbook => privateFeatures.handbook;
  bool get canOpenStock => privateFeatures.stock;

  // Keep the response tied to the verified Auth session. An older read may
  // not replace a newer settings write.
  Future<bool> _refreshPrivateFeatures() async {
    final scope = _activePrivateFeatureScope;
    if (_privateFeatureSaveScope == scope) return false;
    final request = ++_privateFeatureRequest;
    var access = const PrivateFeatureAccess();
    try {
      access = await RepositoryPrivateFeatureAccess(supabase).read();
    } catch (_) {
      // No feature is granted when the server cannot verify access.
    }
    if (notifierDisposed ||
        request != _privateFeatureRequest ||
        scope != _activePrivateFeatureScope) {
      return false;
    }
    _privateFeatures = access;
    _privateFeatureScope = scope;
    notifyListeners();
    return true;
  }

  Future<void> confirmDelegatedHandbookAccess() async {
    if (!canOpenFamilyHandbook ||
        !await _refreshPrivateFeatures() ||
        !canOpenFamilyHandbook) {
      throw StateError('private_handbook_access_required');
    }
  }

  Future<void> setPrivateFeatureAdminAccess(
    PrivateFeature feature,
    bool enabled,
  ) async {
    if (!privateFeatures.canManage) return;
    final scope = _activePrivateFeatureScope;
    if (_privateFeatureSaveScope == scope) return;
    final request = ++_privateFeatureRequest;
    _privateFeatureSaveScope = scope;
    try {
      final access = await RepositoryPrivateFeatureAccess(
        supabase,
      ).save(feature, enabled);
      if (notifierDisposed ||
          request != _privateFeatureRequest ||
          scope != _activePrivateFeatureScope) {
        return;
      }
      _privateFeatures = access;
      _privateFeatureScope = scope;
      notifyListeners();
    } finally {
      if (_privateFeatureSaveScope == scope) _privateFeatureSaveScope = null;
    }
  }

  AuthPage get currentPage => _currentPage;

  Future<void> refreshSubscriptionUsage({bool notify = true}) async {
    if (!_isLoggedIn || _isAnonymous || notifierDisposed) return;
    final request = ++_subscriptionRequest;
    final completion = Completer<void>();
    final fullRead = completion.future;
    _fullSubscriptionRefresh = fullRead;
    _subscriptionUsageReads.clear();
    final owner = _currentAccount;
    final storage = _preferredStorage;
    final userId = supabase.auth.currentUser?.id;
    bool current() =>
        !notifierDisposed &&
        request == _subscriptionRequest &&
        _isLoggedIn &&
        !_isAnonymous &&
        owner == _currentAccount &&
        storage == _preferredStorage &&
        userId == supabase.auth.currentUser?.id;
    try {
      final loaded = await _loadSubscriptionUsage(current);
      if (!current()) return;
      _quotaFreePeriodActive = _applyQuotaFreePeriods(loaded.periods);
      _subscription =
          (isSysAdmin ||
              (_quotaFreePeriodActive && !loaded.snapshot.configurationMissing))
          ? _withUnlimitedUsage(loaded.snapshot)
          : loaded.snapshot;
      _syncLocalCreatePermission();
      if (owner != null &&
          userId != null &&
          !accountVerificationBlocked &&
          (!loaded.snapshot.configurationMissing || isSysAdmin)) {
        unawaited(
          _renewOfflineAccess(
            owner,
            userId,
            isCurrent: () => current() && !accountVerificationBlocked,
          ).catchError((Object error, StackTrace stackTrace) {
            logger.w(
              'Could not renew offline enrollment',
              error: error,
              stackTrace: stackTrace,
            );
          }),
        );
      }
      if (notify) notifyListeners();
    } catch (error, stackTrace) {
      if (!current()) return;
      _markSubscriptionUnverified();
      if (notify) notifyListeners();
      logger.e(
        'Failed to refresh subscription usage',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (identical(_fullSubscriptionRefresh, fullRead)) {
        _fullSubscriptionRefresh = null;
      }
      completion.complete();
    }
  }

  /// Update presentation-only usage after a successful write. An error here
  /// cannot grant permissions, change plans, or discard a verified snapshot.
  Future<void> refreshSubscriptionResource(
    String resource, {
    bool reportFailure = false,
  }) async {
    final tables = _focusedUsageResources[resource];
    if (tables == null) throw ArgumentError.value(resource, 'resource');
    final owner = _currentAccount;
    if (!_isLoggedIn || _isAnonymous || notifierDisposed || owner == null) {
      return;
    }
    final storage = _preferredStorage;
    final userId = supabase.auth.currentUser?.id;
    final fullRevision = _subscriptionRequest;
    final request = Object();
    _subscriptionUsageReads[resource] = request;
    bool current() =>
        !notifierDisposed &&
        _isLoggedIn &&
        !_isAnonymous &&
        _subscriptionRequest == fullRevision &&
        identical(_subscriptionUsageReads[resource], request) &&
        owner == _currentAccount &&
        storage == _preferredStorage &&
        userId == supabase.auth.currentUser?.id;
    try {
      await _fullSubscriptionRefresh;
      if (!current() ||
          _subscription.configurationMissing ||
          _subscription[resource] == null) {
        return;
      }
      final int used;
      if (storage == DataStorageLocation.local) {
        final counts = await _localStore.countByResources(
          owner: owner,
          resources: tables,
        );
        used = tables.fold(0, (total, table) => total + counts[table]!);
      } else {
        used = await ServiceSubscription().fetchResourceUsage(resource);
      }
      if (!current()) return;
      final previous = _subscription[resource]!;
      _subscription = _subscription.copyWithUsage({
        ..._subscription.usage,
        resource: SubscriptionUsage(
          resource: resource,
          used: used,
          quota: previous.quota,
        ),
      });
      notifyListeners();
    } catch (error, trace) {
      if (current()) {
        logger.e(
          'Failed to refresh usage: $resource',
          error: error,
          stackTrace: trace,
        );
        if (reportFailure) rethrow;
      }
    } finally {
      if (identical(_subscriptionUsageReads[resource], request)) {
        _subscriptionUsageReads.remove(resource);
      }
    }
  }

  Future<({SubscriptionSnapshot snapshot, List<QuotaFreePeriod> periods})>
  _loadSubscriptionUsage(bool Function() current) async {
    final loadingAccount = _currentAccount;
    final loadingStorage = _preferredStorage;
    final selectedStoragePlan = _preferredStorage == DataStorageLocation.local
        ? 'local'
        : 'cloud';
    final base = await ServiceSubscription().fetchMyUsage(
      storagePlan: selectedStoragePlan,
    );
    if (!current()) {
      throw StateError('Subscription request scope changed');
    }
    if (base.configurationMissing && !isSysAdmin) {
      return (snapshot: base, periods: base.promotionPeriods!);
    }
    var presented = base;
    if (loadingStorage != DataStorageLocation.local || loadingAccount == null) {
      presented = _withCloudPresentation(base);
    } else {
      try {
        presented = await _withLocalUsage(base, current);
      } catch (error, stackTrace) {
        if (!current()) rethrow;
        // Usage counts are presentation data. A local counting failure must
        // not discard a successfully verified subscription entitlement.
        logger.e(
          'Failed to calculate local subscription usage',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return (snapshot: presented, periods: base.promotionPeriods!);
  }

  bool _applyQuotaFreePeriods(List<QuotaFreePeriod> periods) {
    _scheduleQuotaFreePeriodRefresh(periods);
    final account = normalizeText(_currentAccount);
    final activePeriod = periods
        .where(
          (period) =>
              period.isActive &&
              (period.targetAccounts.isEmpty ||
                  (account.isNotEmpty &&
                      period.targetAccounts.contains(account))),
        )
        .firstOrNull;
    _quotaFreePeriodEndsAt = activePeriod?.endsAt;
    _quotaFreePeriodEndingInDays = null;
    if (activePeriod?.reminderDays case final reminderDays?) {
      final seconds = activePeriod!.endsAt.difference(DateTime.now()).inSeconds;
      final remainingDays = (seconds / Duration.secondsPerDay).ceil();
      if (remainingDays <= reminderDays) {
        _quotaFreePeriodEndingInDays = remainingDays.clamp(0, reminderDays);
      }
    }
    return activePeriod != null;
  }

  void _scheduleQuotaFreePeriodRefresh(List<QuotaFreePeriod> periods) {
    _quotaFreePeriodTimer?.cancel();
    final now = DateTime.now();
    final boundaries =
        periods
            .where((period) => period.enabled)
            .expand((period) => [period.startsAt, period.endsAt])
            .where((boundary) => boundary.isAfter(now))
            .toList(growable: false)
          ..sort();
    if (boundaries.isEmpty) return;
    final boundaryDelay =
        boundaries.first.difference(now) + const Duration(seconds: 1);
    final delay = boundaryDelay > const Duration(days: 1)
        ? const Duration(days: 1)
        : boundaryDelay;
    _quotaFreePeriodTimer = Timer(
      delay,
      () => unawaited(refreshSubscriptionUsage()),
    );
  }

  SubscriptionSnapshot _withUnlimitedUsage(SubscriptionSnapshot base) =>
      base.copyWithUsage({
        for (final entry in base.usage.entries)
          entry.key: SubscriptionUsage(
            resource: entry.value.resource,
            used: entry.value.used,
            quota: -1,
          ),
      });

  SubscriptionSnapshot _withCloudPresentation(SubscriptionSnapshot base) {
    final now = DateTime.now();
    final cloudEntitlements =
        base.entitlements
            .where(
              (entitlement) =>
                  entitlement.storagePlan == 'cloud' &&
                  entitlement.endsAt.isAfter(now),
            )
            .toList(growable: false)
          ..sort((a, b) => b.endsAt.compareTo(a.endsAt));
    final cloudEntitlement = cloudEntitlements.firstOrNull;
    final basePeriodEnd = base.currentPeriodEnd;
    final baseCloudPlus =
        base.isPlus &&
        base.storagePlan == 'cloud' &&
        (basePeriodEnd == null || basePeriodEnd.isAfter(now));

    if (!baseCloudPlus && cloudEntitlement == null) {
      return SubscriptionSnapshot(
        plan: 'free',
        usage: base.usage,
        status: 'inactive',
        storagePlan: 'cloud',
        lastDataActivityAt: base.lastDataActivityAt,
        downgradeGraceEndsAt: base.downgradeGraceEndsAt,
        entitlements: base.entitlements,
        localFreeVersionName: base.localFreeVersionName,
      );
    }

    return SubscriptionSnapshot(
      plan: 'plus',
      usage: base.usage,
      status: baseCloudPlus ? base.status : 'active',
      currentPeriodEnd:
          cloudEntitlement?.endsAt ?? (baseCloudPlus ? basePeriodEnd : null),
      cancelAtPeriodEnd: baseCloudPlus ? base.cancelAtPeriodEnd : false,
      storagePlan: 'cloud',
      quotaMultiplier: cloudEntitlement?.multiplier ?? base.quotaMultiplier,
      quarterlyPricePaidTwd:
          cloudEntitlement?.pricePaidTwd ?? base.quarterlyPricePaidTwd,
      pricingVersionName:
          cloudEntitlement?.versionName ?? base.pricingVersionName,
      pricingEffectiveAt:
          cloudEntitlement?.effectiveAt ?? base.pricingEffectiveAt,
      lastDataActivityAt: base.lastDataActivityAt,
      downgradeGraceEndsAt: base.downgradeGraceEndsAt,
      entitlements: base.entitlements,
      localFreeVersionName: base.localFreeVersionName,
    );
  }

  Future<SubscriptionSnapshot> _withLocalUsage(
    SubscriptionSnapshot base,
    bool Function() current,
  ) async {
    final account = _currentAccount;
    if (account == null || !current()) return base;

    final resources = [
      TableNames.calendarEvents,
      TableNames.accountingDetail,
      TableNames.pointRecordDetail,
      TableNames.memoryTrace,
      'game_grammar',
      'game_sentence',
      'game_translation',
      TableNames.gameSocialScenarios,
    ];
    final counts = await _localStore.countByResources(
      owner: account,
      resources: resources,
    );
    if (!current()) return base;
    int count(String resource) => counts[resource] ?? 0;
    final recommendedEventUsage = base['recommended_events'];
    final recommendedAttractionUsage = base['recommended_attractions'];
    final localUsage = <String, SubscriptionUsage>{
      'calendar_events': SubscriptionUsage(
        resource: 'calendar_events',
        used: count(TableNames.calendarEvents),
        quota: -1,
      ),
      'accounting_detail': SubscriptionUsage(
        resource: 'accounting_detail',
        used: count(TableNames.accountingDetail),
        quota: -1,
      ),
      'point_record_detail': SubscriptionUsage(
        resource: 'point_record_detail',
        used: count(TableNames.pointRecordDetail),
        quota: -1,
      ),
      'memory_trace': SubscriptionUsage(
        resource: 'memory_trace',
        used: count(TableNames.memoryTrace),
        quota: -1,
      ),
      'game_questions': SubscriptionUsage(
        resource: 'game_questions',
        used:
            count('game_grammar') +
            count('game_sentence') +
            count('game_translation') +
            count(TableNames.gameSocialScenarios),
        quota: -1,
      ),
      'recommended_events': ?recommendedEventUsage,
      'recommended_attractions': ?recommendedAttractionUsage,
    };

    final now = DateTime.now();
    final localEntitlements =
        base.entitlements
            .where(
              (entitlement) =>
                  entitlement.storagePlan == 'local' &&
                  entitlement.endsAt.isAfter(now),
            )
            .toList(growable: false)
          ..sort((a, b) => b.endsAt.compareTo(a.endsAt));
    final localEntitlement = localEntitlements.firstOrNull;
    final basePeriodEnd = base.currentPeriodEnd;
    final baseIsActiveLocal =
        base.isPlus &&
        base.storagePlan == 'local' &&
        (basePeriodEnd == null || basePeriodEnd.isAfter(now));

    if (!baseIsActiveLocal && localEntitlement == null) {
      final freeVersion = base.localFreeVersionName;
      if (freeVersion != null) {
        return SubscriptionSnapshot(
          plan: 'free',
          status: 'active',
          storagePlan: 'local',
          pricingVersionName: freeVersion,
          localFreeVersionName: freeVersion,
          usage: localUsage,
          lastDataActivityAt: base.lastDataActivityAt,
          downgradeGraceEndsAt: base.downgradeGraceEndsAt,
          entitlements: base.entitlements,
        );
      }
      return SubscriptionSnapshot(
        plan: 'free',
        usage: {
          for (final entry in localUsage.entries)
            entry.key:
                entry.value.isUnlimited &&
                    const {
                      'calendar_events',
                      'accounting_detail',
                      'point_record_detail',
                      'memory_trace',
                      'game_questions',
                    }.contains(entry.key)
                ? SubscriptionUsage(
                    resource: entry.value.resource,
                    used: entry.value.used,
                    quota: 0,
                  )
                : entry.value,
        },
        status: 'inactive',
        storagePlan: 'local',
        lastDataActivityAt: base.lastDataActivityAt,
        downgradeGraceEndsAt: base.downgradeGraceEndsAt,
        entitlements: base.entitlements,
      );
    }

    return SubscriptionSnapshot(
      plan: 'plus',
      usage: localUsage,
      status: baseIsActiveLocal ? base.status : 'active',
      currentPeriodEnd:
          localEntitlement?.endsAt ??
          (baseIsActiveLocal ? basePeriodEnd : null),
      cancelAtPeriodEnd: baseIsActiveLocal ? base.cancelAtPeriodEnd : false,
      storagePlan: 'local',
      quotaMultiplier:
          localEntitlement?.multiplier ??
          (baseIsActiveLocal ? base.quotaMultiplier : 1),
      quarterlyPricePaidTwd:
          localEntitlement?.pricePaidTwd ??
          (baseIsActiveLocal ? base.quarterlyPricePaidTwd : null),
      pricingVersionName:
          localEntitlement?.versionName ??
          (baseIsActiveLocal ? base.pricingVersionName : null),
      pricingEffectiveAt:
          localEntitlement?.effectiveAt ??
          (baseIsActiveLocal ? base.pricingEffectiveAt : null),
      lastDataActivityAt: base.lastDataActivityAt,
      downgradeGraceEndsAt: base.downgradeGraceEndsAt,
      entitlements: base.entitlements,
      localFreeVersionName: base.localFreeVersionName,
    );
  }

  Future<void> setPreferredStorage(DataStorageLocation location) async {
    final account = _currentAccount;
    if (account == null || _isAnonymous) return;
    final user = supabase.auth.currentUser;
    if (user == null || normalizeText(user.email) != normalizeText(account)) {
      return;
    }
    final scope = _accountValidationScope;
    final revision = ++_storageChangeRevision;
    bool current() =>
        !notifierDisposed &&
        _currentAccount == account &&
        _accountValidationScope == scope &&
        _storageChangeRevision == revision &&
        supabase.auth.currentUser?.id == user.id;
    await _localStore.setPreferredLocation(
      account,
      location,
      isCurrent: current,
    );
    if (!current()) return;
    _localStore.clearLedgerAccountOptionReads(account);
    _preferredStorage = location;
    _personalDataRevision++;
    _markSubscriptionUnverified(pending: true);
    dashboardController?.switchAccount(
      account,
      includeCloudShares: location == DataStorageLocation.cloud,
    );
    notifyListeners();
    if (!current()) return;
    await refreshSubscriptionUsage();
    if (!current()) return;
    _calendarStartupPending = false;
    controllerCalendar?.clearAll();
    try {
      await Future.wait<void>([
        if (dashboardController != null)
          dashboardController!.refreshCore(account: account),
        if (controllerCalendar != null)
          controllerCalendar!.reloadEvents(month: DateTime.now()),
      ]);
    } catch (error, stackTrace) {
      if (!current()) return;
      logger.e(
        'Failed to refresh data after changing storage location',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  int invalidateAfterDateCleanup(Set<PersonalCleanupModule> modules) {
    if (modules.isEmpty || notifierDisposed) return personalDataRevision;
    if (modules.contains(PersonalCleanupModule.calendar)) {
      controllerCalendar?.clearAll();
    }
    _focusedCleanupRevision++;
    for (final module in modules) {
      _cleanupRevisions.update(
        module,
        (revision) => revision + 1,
        ifAbsent: () => 1,
      );
    }
    final revision = ++_personalDataRevision;
    notifyListeners();
    return revision;
  }

  DateCleanupRefresh prepareDateCleanupRefresh() {
    final account = currentAccount;
    final storage = preferredStorage;
    final revision = personalDataRevision;
    final dashboard = dashboardController;
    final calendar = controllerCalendar;
    bool current() =>
        !notifierDisposed &&
        account != null &&
        currentAccount == account &&
        preferredStorage == storage &&
        personalDataRevision == revision;

    Future<bool> usage(PersonalCleanupModule module) async {
      await refreshSubscriptionResource(
        module.resources.single,
        reportFailure: true,
      );
      return true;
    }

    Future<bool> ledger({required bool points}) async {
      if (dashboard == null) return true;
      String? selected() => points
          ? dashboard.setting.pointAccountId
          : dashboard.setting.accountingAccountId;
      final id = selected();
      if (id == null || dashboard.sharedLedger(points: points) != null) {
        return true;
      }
      if (points) {
        await dashboard.refreshPoints(accountId: id);
      } else {
        await dashboard.refreshAccounting(accountId: id);
      }
      return selected() != id ||
          dashboard.sharedLedger(points: points) != null ||
          !dashboard.hasFailed(
            points ? DashboardSection.points : DashboardSection.accounting,
          );
    }

    return DateCleanupRefreshPlan(
      isCurrent: current,
      reads: {
        PersonalCleanupModule.calendar: [
          if (calendar != null)
            () async {
              await calendar.refreshVisibleAfterCleanup();
              return !calendar.visibleMonthLoad.failed;
            },
          if (dashboard != null && account != null)
            () async {
              await dashboard.refreshTodaySchedule(account: account);
              return !dashboard.hasFailed(DashboardSection.todaySchedule);
            },
          () => usage(PersonalCleanupModule.calendar),
        ],
        PersonalCleanupModule.accounting: [
          () => ledger(points: false),
          () => usage(PersonalCleanupModule.accounting),
        ],
        PersonalCleanupModule.points: [
          () => ledger(points: true),
          () => usage(PersonalCleanupModule.points),
        ],
        PersonalCleanupModule.memories: [
          () => usage(PersonalCleanupModule.memories),
        ],
      },
    ).run;
  }

  Future<void> refreshAfterPersonalDataCleanup() async {
    final account = _currentAccount;
    final storage = _preferredStorage;
    final revision = _personalDataRevision;
    await refreshSubscriptionUsage(notify: false);
    if (notifierDisposed ||
        account != _currentAccount ||
        storage != _preferredStorage ||
        revision != _personalDataRevision) {
      return;
    }
    _personalDataRevision++;
    dashboardController?.switchAccount(
      account,
      includeCloudShares: _preferredStorage == DataStorageLocation.cloud,
    );
    controllerCalendar?.clearAll();
    notifyListeners();
    if (account == null) return;
    try {
      await Future.wait<void>([
        if (dashboardController != null)
          dashboardController!.refreshCore(account: account),
        if (controllerCalendar != null)
          controllerCalendar!.reloadEvents(month: DateTime.now()),
      ]);
    } catch (error, stackTrace) {
      logger.e(
        'Failed to refresh data after personal data cleanup',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  String _prefilledEmail = '';
  String get prefilledEmail => _prefilledEmail;

  // =========================================================
  // 🔹 統一狀態更新入口
  void _update(VoidCallback fn, {bool notify = true}) {
    fn();
    if (notify) notifyListeners();
  }

  void _handleSignedOut() {
    _loginStateRevision++;
    _storageChangeRevision++;
    _calendarStartupPending = false;
    if (!_isLoggedIn && _currentAccount == null && !_isLoading) return;
    final signedOutAccount = _currentAccount;
    if (_currentAccount != null && !_isAnonymous) {
      _prefilledEmail = _currentAccount!;
      _localStore.clearLedgerAccountOptionReads(_currentAccount!);
    }

    _update(() {
      _isLoading = false;
      _isLoggedIn = false;
      _isAnonymous = false;
      _accountScopeRevision++;
      _storageSetupGuideEligible = false;
      _currentAccount = null;
      _accountType = 'personal';
      _subscription = SubscriptionSnapshot.free;
      _quotaFreePeriodActive = false;
      _quotaFreePeriodEndingInDays = null;
      _quotaFreePeriodEndsAt = null;
      _preferredStorage = DataStorageLocation.cloud;
      _currentPage = AuthPage.login;
      _lastAccountValidationAt = null;
      _lastAccountValidationResult = null;
      _accountValidationInFlight = null;
      _queuedAccountValidation = null;
      _accountValidationScope++;
      _subscriptionRequest++;
    }, notify: false);

    dashboardController?.switchAccount(null);
    controllerCalendar?.clearAll();
    _accountValidationTimer?.cancel();
    _accountValidationTimer = null;
    AppNavigator.returnToRoot();
    if (signedOutAccount != null) {
      _localStore.clearCreatePermission(signedOutAccount);
    }
    notifyListeners();
  }

  /// Verifies that the authenticated user still exists on the Auth server.
  ///
  /// Deleting a user in Supabase does not immediately remove the cached JWT
  /// from another open device or browser tab. A remote `getUser` request is
  /// therefore required before access is allowed. Temporary failures retain
  /// the session, but do not count as successful validation.
  Future<AccountValidationResult> validateCurrentAccount({bool force = false}) {
    if (isOfflineUnlocked) {
      return offline
          .recheck(force: force)
          .then((_) => AccountValidationResult.unavailable);
    }
    if (notifierDisposed) {
      return Future.value(AccountValidationResult.unavailable);
    }
    if (!_isLoggedIn || _isAnonymous) {
      return Future.value(AccountValidationResult.valid);
    }

    final queued = _queuedAccountValidation;
    if (queued != null) return queued;
    final inFlight = _accountValidationInFlight;
    final scope = _accountValidationScope;
    if (inFlight != null) {
      if (!force) return inFlight;
      final userId = supabase.auth.currentUser?.id;
      late final Future<AccountValidationResult> followUp;
      followUp = inFlight.then<AccountValidationResult>((result) {
        if (identical(_queuedAccountValidation, followUp)) {
          _queuedAccountValidation = null;
        }
        if (result == AccountValidationResult.signedOut) return result;
        if (notifierDisposed ||
            scope != _accountValidationScope ||
            userId != supabase.auth.currentUser?.id) {
          return AccountValidationResult.unavailable;
        }
        return validateCurrentAccount(force: true);
      });
      _queuedAccountValidation = followUp;
      return followUp;
    }

    final now = DateTime.now();
    final lastValidation = _lastAccountValidationAt;
    if (!force &&
        lastValidation != null &&
        now.difference(lastValidation) < const Duration(hours: 2)) {
      _accountValidationTimer ??= Timer(
        const Duration(hours: 2) - now.difference(lastValidation),
        () {
          _accountValidationTimer = null;
          unawaited(validateCurrentAccount(force: true));
        },
      );
      return Future.value(
        _lastAccountValidationResult ?? AccountValidationResult.unavailable,
      );
    }

    _accountValidationTimer?.cancel();
    _accountValidationTimer = null;
    invalidateModuleGrantVerification();
    final userId = supabase.auth.currentUser?.id;
    final retrying = accountVerificationFailed;
    if (retrying) _lastAccountValidationResult = null;
    bool current() =>
        !notifierDisposed &&
        scope == _accountValidationScope &&
        userId == supabase.auth.currentUser?.id;
    final validation = _validateCurrentAccountRemotely(current).then((
      result,
    ) async {
      if (result != AccountValidationResult.signedOut && !current()) {
        return AccountValidationResult.unavailable;
      }
      if (result != AccountValidationResult.signedOut &&
          _queuedAccountValidation == null) {
        final account = _currentAccount;
        if (result == AccountValidationResult.valid &&
            account != null &&
            userId != null) {
          final token = supabase.auth.currentSession?.accessToken;
          _moduleGrantVerification = ModuleGrantVerification(
            normalizeText(account),
            () =>
                current() &&
                _isLoggedIn &&
                _currentAccount == account &&
                token == supabase.auth.currentSession?.accessToken,
          );
        }
        final changed = _lastAccountValidationResult != result;
        _lastAccountValidationResult = result;
        if (changed) notifyListeners();
        if (result == AccountValidationResult.valid) {
          await _refreshPrivateFeatures();
        }
      }
      return result;
    });
    late final Future<AccountValidationResult> tracked;
    tracked = validation.whenComplete(() {
      if (identical(_accountValidationInFlight, tracked)) {
        _accountValidationInFlight = null;
      }
    });
    _accountValidationInFlight = tracked;
    if (retrying) notifyListeners();
    return tracked.then<AccountValidationResult>((result) {
      if (result == AccountValidationResult.signedOut || !current()) {
        return result;
      }
      // Initial session restoration must also wait for the queued check,
      // rather than opening protected views on the superseded response.
      final next = _queuedAccountValidation;
      if (next != null) return next;
      return result;
    });
  }

  Future<AccountValidationResult> _validateCurrentAccountRemotely(
    bool Function() current,
  ) async {
    _lastAccountValidationAt = DateTime.now();
    final localUser = supabase.auth.currentUser;
    if (localUser == null) {
      _handleSignedOut();
      return AccountValidationResult.signedOut;
    }

    try {
      final recoveredSession = supabase.auth.currentSession;
      if (recoveredSession?.isExpired ?? false) {
        await supabase.auth.refreshSession();
        if (!current()) {
          return AccountValidationResult.unavailable;
        }
      }
      final response = await supabase.auth.getUser();
      if (!current()) {
        return AccountValidationResult.unavailable;
      }
      final remoteUser = response.user;
      if (remoteUser == null || remoteUser.id != localUser.id) {
        await _signOutInvalidAccount();
        return AccountValidationResult.signedOut;
      }
      try {
        final disabled = await supabase.rpc(
          'is_my_life_pilot_account_disabled',
        );
        if (!current()) {
          return AccountValidationResult.unavailable;
        }
        if (disabled == true) {
          await _signOutInvalidAccount(revokeOffline: true);
          return AccountValidationResult.signedOut;
        }
        if (disabled != false) {
          throw const FormatException('Invalid account verification response');
        }
      } on PostgrestException catch (error) {
        if (error.code == 'PT401' && error.message == 'user_banned') {
          if (!current()) {
            return AccountValidationResult.unavailable;
          }
          await _signOutInvalidAccount(revokeOffline: true);
          return AccountValidationResult.signedOut;
        }
        rethrow;
      }
      return AccountValidationResult.valid;
    } on AuthException catch (error, stackTrace) {
      if (!current()) {
        return AccountValidationResult.unavailable;
      }
      if (_isInvalidRemoteAccount(error)) {
        logger.w(
          'The signed-in account no longer exists or its session is invalid.',
          error: error,
          stackTrace: stackTrace,
        );
        await _signOutInvalidAccount(
          revokeOffline: _isRevokedRemoteAccount(error),
        );
        return AccountValidationResult.signedOut;
      }
      logger.w(
        'Unable to validate the signed-in account right now.',
        error: error,
        stackTrace: stackTrace,
      );
      return AccountValidationResult.unavailable;
    } catch (error, stackTrace) {
      logger.w(
        'Unable to validate the signed-in account right now.',
        error: error,
        stackTrace: stackTrace,
      );
      return AccountValidationResult.unavailable;
    }
  }

  bool _isInvalidRemoteAccount(AuthException error) {
    final code = error.code?.toLowerCase();
    final statusCode = error.statusCode;
    final message = error.message.toLowerCase();
    return code == 'user_not_found' ||
        code == 'session_not_found' ||
        code == 'invalid_jwt' ||
        code == 'user_banned' ||
        statusCode == '401' ||
        message.contains('user from sub claim in jwt does not exist') ||
        message.contains('user not found') ||
        message.contains('session not found');
  }

  bool _isRevokedRemoteAccount(AuthException error) {
    final code = error.code?.toLowerCase();
    final message = error.message.toLowerCase();
    return code == 'user_not_found' ||
        code == 'user_banned' ||
        message.contains('user from sub claim in jwt does not exist') ||
        message.contains('user not found');
  }

  Future<void> _signOutInvalidAccount({bool revokeOffline = false}) {
    final account = supabase.auth.currentUser?.email ?? _currentAccount;
    final revoke = revokeOffline && account != null
        ? offline.profiles.remove(normalizeText(account)).catchError((
            Object error,
            StackTrace stackTrace,
          ) {
            logger.w(
              'Could not revoke offline enrollment',
              error: error,
              stackTrace: stackTrace,
            );
          })
        : Future<void>.value();
    final inFlight = _invalidAccountSignOutInFlight;
    if (inFlight != null) {
      return Future.wait<void>([revoke, inFlight]).then((_) {});
    }

    final future = revoke.then((_) => _performInvalidAccountSignOut());
    _invalidAccountSignOutInFlight = future;
    return future.whenComplete(() {
      if (identical(_invalidAccountSignOutInFlight, future)) {
        _invalidAccountSignOutInFlight = null;
      }
    });
  }

  Future<void> _performInvalidAccountSignOut() async {
    try {
      await supabase.auth.signOut(scope: SignOutScope.local);
    } catch (error, stackTrace) {
      logger.w(
        'Failed to clear the invalid Supabase session normally.',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (_isLoggedIn || _currentAccount != null) {
      _handleSignedOut();
    }
  }

  // =========================================================
  // 🧩 檢查登入狀態
  Future<void> checkLoginStatus() async {
    if (notifierDisposed) return;
    if (isOfflineUnlocked || _manualLoginRequired) {
      _handleSignedOut();
      return;
    }
    final revision = ++_loginStateRevision;
    final storageRevision = _storageChangeRevision;
    final user = supabase.auth.currentUser;
    bool current() =>
        !notifierDisposed &&
        revision == _loginStateRevision &&
        supabase.auth.currentUser?.id == user?.id &&
        supabase.auth.currentUser?.email == user?.email;
    _update(() => _isLoading = true, notify: false);

    try {
      final needsOnlineSignIn =
          user != null && await _localStore.offlineRequiresOnlineSignIn();
      if (!current()) return;
      if (needsOnlineSignIn && _currentPage != AuthPage.resetPassword) {
        _manualLoginRequired = true;
        _handleSignedOut();
        return;
      }
      final anonymous = user?.isAnonymous ?? false;
      final account = anonymous ? AuthConstants.guest : user?.email;
      final accountType = user?.userMetadata?['account_type'] == 'vendor'
          ? 'vendor'
          : 'personal';
      var location = DataStorageLocation.cloud;
      if (!anonymous && account != null) {
        final initialStorage = accountType == 'personal'
            ? switch (user?.appMetadata['default_storage']) {
                'local' => DataStorageLocation.local,
                'cloud' => DataStorageLocation.cloud,
                _ => null,
              }
            : null;
        location = initialStorage != null
            ? await _localStore.initializePreferredLocation(
                account,
                initialStorage,
                isCurrent: () =>
                    current() && storageRevision == _storageChangeRevision,
              )
            : await _localStore.preferredLocation(account) ??
                  DataStorageLocation.cloud;
        if (!current()) return;
      }
      final oldAccount = _currentAccount;
      final accountChanged = oldAccount != account;
      if (accountChanged && oldAccount != null) {
        _localStore.clearLedgerAccountOptionReads(oldAccount);
      }
      if (accountChanged) _calendarStartupPending = user != null;

      // 有時在剛登入／註冊完畢會延遲更新；
      _update(() {
        _isLoggedIn = user != null;
        _isAnonymous = anonymous;
        if (_currentAccount != account) _accountScopeRevision++;
        _currentAccount = account;
        if (accountChanged) {
          _lastAccountValidationAt = null;
          _lastAccountValidationResult = null;
          _accountValidationInFlight = null;
          _queuedAccountValidation = null;
          _accountValidationScope++;
          _subscriptionRequest++;
        }
        _accountType = accountType;
        _storageSetupGuideEligible =
            !anonymous &&
            accountType == 'personal' &&
            user?.appMetadata['storage_setup_guide'] == 1;
        if (accountChanged || storageRevision == _storageChangeRevision) {
          _preferredStorage = location;
        }
        if (_currentPage != AuthPage.resetPassword) {
          _currentPage = _isLoggedIn ? AuthPage.pageMain : AuthPage.login;
        }
      }, notify: false);

      if (accountChanged &&
          account != null &&
          !anonymous &&
          storesNewDataLocally) {
        _localStore.setCreateAllowed(account, false);
      }

      // Change the local scope immediately, but do not start protected reads
      // until the recovered session has been verified.
      if (!_isLoggedIn) {
        controllerCalendar?.clearAll();
        dashboardController?.switchAccount(null);
      } else if (accountChanged) {
        controllerCalendar?.clearAll();
        dashboardController?.switchAccount(
          _currentAccount,
          includeCloudShares: _preferredStorage == DataStorageLocation.cloud,
        );
      }

      if (_isLoggedIn && !_isAnonymous) {
        if (accountChanged) {
          _markSubscriptionUnverified(pending: true);
        }
        final validation = await validateCurrentAccount(force: true);
        if (!current() || validation != AccountValidationResult.valid) return;
      }

      if (_isLoggedIn &&
          _calendarStartupPending &&
          storageRevision == _storageChangeRevision) {
        if (_preferredStorage == DataStorageLocation.cloud) {
          await controllerCalendar?.syncCompletedEventReminders();
          if (!current() || storageRevision != _storageChangeRevision) return;
        }
        _calendarStartupPending = false;
        unawaited(_loadCalendarAfterLogin());
      }

      if (_isLoggedIn && !_isAnonymous) {
        unawaited(_refreshSubscriptionAfterStartup());
      }
    } catch (error, stackTrace) {
      if (!current()) return;
      logger.e(
        'Failed to restore login state',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (current()) _update(() => _isLoading = false);
    }
  }

  Future<void> _loadCalendarAfterLogin() async {
    try {
      await controllerCalendar?.reloadEvents(month: DateTime.now());
    } catch (error, stackTrace) {
      logger.e(
        'Failed to load calendar after restoring login state',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _refreshSubscriptionAfterStartup() => refreshSubscriptionUsage();

  void _markSubscriptionUnverified({bool pending = false}) {
    _subscription = SubscriptionSnapshot(
      plan: 'unverified',
      usage: const {},
      status: pending ? 'verification_pending' : 'verification_unavailable',
      storagePlan: _preferredStorage.name,
    );
    _quotaFreePeriodActive = false;
    _quotaFreePeriodEndingInDays = null;
    _quotaFreePeriodEndsAt = null;
    _syncLocalCreatePermission();
  }

  // =========================================================
  // 🔐 通用登入邏輯（登入/匿名登入/註冊共用）
  Future<String?> _authenticate(Future<String?> Function() action) async {
    final loginRevision = _loginStateRevision;
    _update(() => _isLoading = true, notify: false);
    try {
      final error = await action();
      if (error != null) return error;
      await _localStore.setOfflineRequiresOnlineSignIn(false);
      _manualLoginRequired = false;
      await checkLoginStatus();
      return null;
    } catch (e, st) {
      logger.e('Auth Error: $e\n$st');
      return ErrorFields.loginError;
    } finally {
      if (!notifierDisposed && loginRevision == _loginStateRevision) {
        _update(() => _isLoading = false, notify: false);
      }
    }
  }

  // -------------------- 登入 --------------------
  Future<String?> login({required String email, required String password}) =>
      _authenticate(() async {
        final error = await ServiceAuth.login(email: email, password: password);
        if (error == ErrorFields.accountDisabled) {
          await offline.profiles.remove(normalizeText(email));
        }
        return error;
      });

  // -------------------- 登出 --------------------
  Future<String?> logout() async {
    _update(() => _isLoading = true, notify: false);

    if (isOfflineUnlocked) {
      offline.lock();
      return null;
    }
    final error = await ServiceAuth.logout();
    if (error != null) {
      _update(() => _isLoading = false);
      return error;
    }

    // Supabase normally emits signedOut before signOut() completes. Let that
    // event perform the single shared teardown. If a platform omits the event,
    // fall back to the same idempotent path here instead of clearing the
    // Provider tree a second time.
    if (_isLoggedIn || _currentAccount != null || _isLoading) {
      _handleSignedOut();
    }
    return null;
  }

  // -------------------- 頁面切換 --------------------
  void goToPage(AuthPage page, {String? email}) {
    _update(() {
      if (email != null) _prefilledEmail = email;
      _currentPage = page;
    });
  }

  void goToRegister({String? email, String accountType = 'personal'}) {
    _registrationAccountType = accountType == 'vendor' ? 'vendor' : 'personal';
    goToPage(AuthPage.register, email: email);
  }

  void goBackToLogin({String? email}) => goToPage(AuthPage.login, email: email);

  @override
  void dispose() {
    if (isOfflineUnlocked) OfflineNetworkBoundary.active = false;
    offline.dispose();
    _authSubscription?.cancel();
    _externalAuthAccountSubscription?.cancel();
    _passwordRecoveryLinkSubscription?.cancel();
    _invalidSessionSubscription?.cancel();
    _quotaFreePeriodTimer?.cancel();
    _accountValidationTimer?.cancel();
    super.dispose();
  }
}
