import 'dart:async';
import 'package:life_pilot/memory_trace/model_memory_browse_selection.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/apps/service_module.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:url_launcher/url_launcher.dart';

class ControllerPageMain extends SafeChangeNotifier {
  ControllerPageMain({
    required ControllerAuth auth,
    required this._loc,
    required Locale initialLocale,
    ServiceModule? serviceModule,
  }) : _auth = auth,
       _locale = initialLocale,
       _serviceModule = serviceModule ?? ServiceModule(),
       _accountKey = normalizeText(auth.currentAccount),
       _wasAdmin = auth.isSysAdmin,
       _hadStockAccess = auth.canOpenStock,
       _wasVendor = auth.isVendor,
       _selectedPage = auth.isVendor
           ? PageType.vendorDashboard
           : PageType.home {
    unawaited(_reloadModules());
  }

  static const basePages = <PageType>[
    PageType.home,
    PageType.personalEvent,
    PageType.recommendEvent,
    PageType.recommendPlaces,
    PageType.memoryTrace,
    PageType.accountRecords,
  ];

  static const vendorPages = <PageType>[
    PageType.vendorDashboard,
    PageType.recommendEvent,
    PageType.recommendPlaces,
  ];

  static const grantablePageKeys = <PageType, String>{
    PageType.pointsRecord: 'pointsRecord',
    PageType.game: 'game',
    PageType.ai: 'ai',
    PageType.businessPlan: 'businessPlan',
    PageType.feedbackAdmin: 'feedbackAdmin',
  };

  ControllerAuth _auth;
  AppLocalizations _loc;
  Locale _locale;
  final ServiceModule _serviceModule;
  String? _accountKey;
  bool _wasAdmin;
  bool _hadStockAccess;
  bool _wasVendor;
  Set<String> _moduleKeys = const {};
  Object? modulesError;
  int _moduleRequest = 0;
  RefreshRequestCoordinator _moduleLoads = RefreshRequestCoordinator();
  PageType _selectedPage;
  final Map<PageType, String?> _pendingCities = {};
  Timer? _debounce;

  ControllerAuth get auth => _auth;
  AppLocalizations get loc => _loc;
  Locale get locale => _locale;
  PageType get selectedPage => _selectedPage;

  List<PageType> get availablePages {
    if (auth.isVendor) return vendorPages;
    final pages = <PageType>[...basePages];
    for (final entry in grantablePageKeys.entries) {
      if (auth.isSysAdmin || _moduleKeys.contains(entry.value)) {
        pages.add(entry.key);
      }
    }
    if (auth.canOpenStock) pages.add(PageType.stock);
    return pages;
  }

  bool canAccess(PageType page) => availablePages.contains(page);

  void changePage(PageType newPage, {String? city}) {
    if (!canAccess(newPage)) return;
    if (city != null) {
      _pendingCities[newPage] = city.trim().isEmpty ? null : city.trim();
    }
    if (newPage == PageType.ai) {
      unawaited(_openAI());
      return;
    }
    if (newPage == _selectedPage) return;
    _selectedPage = newPage;
    _notifyDebounced();
  }

  String? takePendingCity(PageType page) => _pendingCities.remove(page);

  Future<void> refreshModules() => _reloadModules(force: true);

  Future<void> _reloadModules({bool force = false}) {
    if (notifierDisposed) return Future<void>.value();
    final loads = _moduleLoads;
    if (force && loads.isRunning) _moduleRequest++;
    return loads.run(() async {
      if (notifierDisposed || !identical(loads, _moduleLoads)) return;
      await _readModules(force: force);
    }, force: force);
  }

  Future<void> _readModules({required bool force}) async {
    final account = _accountKey;
    final request = ++_moduleRequest;
    if (account == null || account.isEmpty || auth.isSysAdmin) {
      _moduleKeys = const {};
      modulesError = null;
      _validateSelectedPage();
      _notifyDebounced();
      return;
    }
    modulesError = null;
    if (force) _notifyDebounced();
    try {
      if (force) auth.invalidateModuleGrantVerification();
      final verification = auth.moduleGrantVerification;
      final keys =
          await (!force && verification != null && verification.accepts(account)
              ? _serviceModule.loadVerifiedMenu(account, verification)
              : _serviceModule.loadModulesFromServer(account, force: force));
      if (request != _moduleRequest || account != _accountKey) return;
      _moduleKeys = keys.toSet();
      _validateSelectedPage();
    } catch (error) {
      if (request == _moduleRequest && account == _accountKey) {
        modulesError = error;
      }
    } finally {
      if (request == _moduleRequest && account == _accountKey) {
        _notifyDebounced();
      }
    }
  }

  Future<void> _openAI() async {
    final uri = Uri.parse('https://chatgpt.com/zh-TW');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      logger.e('Can\'t open ChatGPT');
    }
  }

  void updateLocalization(
    AppLocalizations loc,
    Locale locale,
    ControllerAuth? auth,
  ) {
    var changed = false;
    var sessionChanged = false;
    if (auth != null) {
      final nextAccount = normalizeText(auth.currentAccount);
      final nextIsAdmin = auth.isSysAdmin;
      final nextIsVendor = auth.isVendor;
      sessionChanged =
          nextAccount != _accountKey ||
          nextIsAdmin != _wasAdmin ||
          nextIsVendor != _wasVendor;
      _auth = auth;
      _syncMemoryBrowseScope();
      if (_hadStockAccess != auth.canOpenStock) {
        _hadStockAccess = auth.canOpenStock;
        _validateSelectedPage();
        changed = true;
      }
      if (sessionChanged) {
        _moduleRequest++;
        _moduleLoads = RefreshRequestCoordinator();
        _accountKey = nextAccount;
        _wasAdmin = nextIsAdmin;
        _wasVendor = nextIsVendor;
        _moduleKeys = const {};
        modulesError = null;
        _selectedPage = nextIsVendor ? PageType.vendorDashboard : PageType.home;
        changed = true;
      }
    }
    if (_loc != loc) {
      _loc = loc;
      changed = true;
    }
    if (_locale != locale) {
      _locale = locale;
      changed = true;
    }
    if (sessionChanged) unawaited(_reloadModules());
    if (changed) _notifyDebounced();
  }

  Object? _memoryBrowseKey;
  Object _memoryBrowseScope = Object();
  MemoryBrowseSelection? _memoryBrowseSelection;

  void _syncMemoryBrowseScope() {
    final key = (
      auth,
      auth.currentAccount,
      auth.preferredStorage,
      auth.accountScopeRevision,
      auth.isLoggedIn,
      auth.accountVerificationBlocked,
    );
    if (key == _memoryBrowseKey) return;
    _memoryBrowseKey = key;
    _memoryBrowseScope = Object();
    _memoryBrowseSelection = null;
  }

  ({Object scope, MemoryBrowseSelection? selection}) get memoryBrowse {
    _syncMemoryBrowseScope();
    return (scope: _memoryBrowseScope, selection: _memoryBrowseSelection);
  }

  void rememberMemoryBrowse(Object scope, MemoryBrowseSelection selection) {
    if (!notifierDisposed && identical(memoryBrowse.scope, scope)) {
      _memoryBrowseSelection = selection;
    }
  }

  void _validateSelectedPage() {
    if (!availablePages.contains(_selectedPage)) {
      _selectedPage = PageType.home;
      if (auth.isVendor) _selectedPage = PageType.vendorDashboard;
    }
  }

  void _notifyDebounced() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 80), notifyListeners);
  }

  @override
  void dispose() {
    _moduleRequest++;
    _debounce?.cancel();
    super.dispose();
  }
}
