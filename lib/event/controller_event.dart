import 'dart:async';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
import 'package:life_pilot/memory_trace/model_memory_browse_selection.dart';
import 'package:life_pilot/memory_trace/model_memory_paging.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart'
    show RouteViewScope;

import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/event/model_event_page.dart';
import 'package:life_pilot/event/model_event_load_policy.dart';
import 'package:life_pilot/event/model_memory_browser_page.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/event/model_event_preference.dart';
import 'package:life_pilot/event/model_event_view_cache.dart';
import 'package:life_pilot/event/public_event_refresh.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/event/service_event_public.dart';
import 'package:life_pilot/event/service_event_transfer.dart';
import 'package:life_pilot/event/event_refresh_policy.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/service_event_tracking.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/model_event_weather.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/service/service_weather.dart';

typedef SubmissionSavedCallback =
    void Function({
      required EventItem? previous,
      required EventItem current,
      required bool attraction,
    });

typedef SubmissionDeletedCallback =
    void Function({required EventItem previous, required bool attraction});

class ControllerEvent extends SafeChangeNotifier {
  final memoryDetailOpening = ControllerMemoryOpening();
  final memoryEditorOpening = ControllerMemoryOpening();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ControllerAuth auth;
  final ServiceEvent _serviceEvent;
  final ServiceWeather _serviceWeather;
  final ModelEvent _modelEvent;
  final String _tableName;
  final String? _toTableName;
  final ServiceEventTransfer _serviceEventTransfer;
  final ServiceEventPublic _serviceEventPublic;
  final bool _ownsServiceEventPublic;
  final EventTrackingService tracking;
  final Future<void> Function()? onCalendarReload;
  final SubmissionSavedCallback? onSubmissionSaved;
  final SubmissionDeletedCallback? onSubmissionDeleted;
  bool _isLoadingEvents = false;
  bool _hasLoadedEventsSuccessfully = false;
  Object? _loadEventsError;
  final Set<String> _weatherPreloadAttemptedIds = {};
  final Map<String, EventViewModel> _pendingWeatherPreloads = {};
  Future<void> _weatherPreloadQueue = Future<void>.value();
  Timer? _weatherPreloadDebounce;
  int _publicEventServiceOperations = 0;
  bool _publicEventServiceClosed = false;
  int _filterRevision = 0;
  RecommendationQuickFilters _quickFilters = noRecommendationQuickFilters;
  RecommendationQuickFilters get quickFilters => _quickFilters;

  void selectRecommendationAge(RecommendationAgeBand age) {
    if (_disposed || _quickFilters.age == age) return;
    _quickFilters = _quickFilters.withAge(age);
    _filterRevision++;
    notifyListeners();
  }

  void toggleRecommendationQuickFilter(RecommendationQuickFilter filter) {
    if (_disposed) return;
    _quickFilters = _quickFilters.toggle(filter);
    _filterRevision++;
    notifyListeners();
  }

  Timer? _searchDebounce;
  bool _isLoadingMoreMemory = false;
  Object? _memoryLoadMoreError;
  bool _hasMoreMemory = true;
  EventSearchLabels? _memoryBrowserLabels;
  Set<String> _memoryCities = const {};
  Map<String, int> _memoryCityCounts = const {};
  int _memoryMatchCount = 0;
  Set<String> get memoryCities => _memoryCities;
  String? get memoryCity =>
      _memoryCities.length == 1 ? _memoryCities.first : null;
  MemoryBrowseSelection get memoryBrowseSelection => (
    keywords: _searchDebounce?.isActive == true
        ? _searchController.text.trim()
        : _modelEvent.searchFilter.keywords,
    startDate: _modelEvent.searchFilter.startDate,
    endDate: _modelEvent.searchFilter.endDate,
    cities: _memoryCities,
    showSearch: _modelEvent.showSearchPanel,
  );

  void restoreMemoryBrowse(MemoryBrowseSelection selection) {
    _modelEvent.updateStartDate(selection.startDate);
    _modelEvent.updateEndDate(selection.endDate);
    _modelEvent.updateSearchKeywords(selection.keywords);
    _modelEvent.setSearchPanelVisible(selection.showSearch);
    _searchController.text = selection.keywords;
    _memoryCities = Set.unmodifiable(selection.cities);
  }

  Map<String, int> get memoryCityCounts => _memoryCityCounts;
  int get memoryMatchCount => _memoryMatchCount;
  List<EventItem> get memoryBrowserEvents => _modelEvent.events;

  Future<EventItem> readMemoryDetail(String id) async {
    final owner = auth.currentAccount;
    final storage = auth.preferredStorage;
    final revision = auth.personalDataRevision;
    final generation = _dataScopeGeneration;
    if (_tableName != TableNames.memoryTrace ||
        owner == null ||
        owner.isEmpty ||
        !_isCurrentDataScope(generation)) {
      throw StateError('Memory unavailable');
    }
    final detail = await _serviceEvent.readMemoryDetail(
      owner: owner,
      storage: storage,
      id: id,
    );
    if (!_isCurrentDataScope(generation) ||
        auth.personalDataRevision != revision ||
        detail.id != id) {
      throw StateError('Memory scope changed');
    }
    return detail;
  }

  Future<EventItem> readEditableMemory(String id) async {
    final detail = await readMemoryDetail(id);
    _requireMemoryOwner(detail);
    return detail;
  }

  void _requireMemoryOwner(EventItem event) {
    if (!canDelete(
      account: event.account ?? '',
      isApproved: event.isApproved,
    )) {
      throw StateError('Memory unavailable for modification');
    }
  }

  // Memory rows can include embedded photos. Keep their logical page smaller
  // without changing the date window or the recommended-content page size.
  int get _cloudPageSize =>
      ModelEventLoadPolicy.forTable(_tableName).cloudPageSize;
  int _nextCloudOffset = 0;
  bool _isLoadingMoreEvents = false;
  bool _recommendedPageFailed = false;
  bool _hasMoreEvents = true;
  late String _dataScopeKey;
  int _dataScopeGeneration = 0;
  int _eventLoadRevision = 0;
  int _memoryUsageRevision = 0;
  bool _memoryUsageRefreshFailed = false;
  bool get memoryUsageRefreshFailed => _memoryUsageRefreshFailed;
  RefreshRequestCoordinator _eventLoads = RefreshRequestCoordinator();
  final Set<String> _pendingPreferences = {};
  Future<void>? _pageInitialization;

  ControllerEvent({
    required this.auth,
    required ServiceEvent serviceEvent,
    required this._serviceWeather,
    required this._modelEvent,
    required this._tableName,
    this._toTableName,
    ServiceEventPublic? serviceEventPublic,
    this.onCalendarReload,
    this.onSubmissionSaved,
    this.onSubmissionDeleted,
    EventTrackingService? eventTracking,
  }) : tracking = eventTracking ?? EventTrackingService(),
       _serviceEvent = serviceEvent,
       _serviceEventPublic = serviceEventPublic ?? ServiceEventPublic(),
       _ownsServiceEventPublic = serviceEventPublic == null,
       _serviceEventTransfer = ServiceEventTransfer(
         currentAccount: auth.currentAccount ?? '',
         serviceEvent: serviceEvent,
       ) {
    _dataScopeKey = _currentDataScopeKey;
    auth.addListener(_handleAuthChange);
  }

  String get _currentDataScopeKey =>
      '${auth.currentAccount ?? ''}|${auth.preferredStorage.name}|'
      '${auth.accountScopeRevision}|${auth.accountVerificationBlocked}|'
      '${auth.isOfflineUnlocked}';

  void _handleAuthChange() {
    final nextKey = _currentDataScopeKey;
    if (nextKey == _dataScopeKey) return;
    _dataScopeKey = nextKey;
    _dataScopeGeneration++;
    _eventLoadRevision++;
    _memoryUsageRefreshFailed = false;
    _eventLoads = RefreshRequestCoordinator();
    _pageInitialization = null;
    _isRefreshingPublicEvents = false;
    _hasCheckedPublicEventsUpdate = false;
    _publicEventsUpdatedToday = false;
    _publicEventsRefreshRunning = false;
    _lastPublicEventRefreshSummary = const PublicEventRefreshSummary.empty();
    _publicEventRefreshFeedback = const PublicEventRefreshSummary.empty();
    _isLoadingEvents = false;
    _isLoadingMoreMemory = false;
    _memoryLoadMoreError = null;
    _isLoadingMoreEvents = false;
    _recommendedPageFailed = false;
    _hasLoadedEventsSuccessfully = false;
    _loadEventsError = null;
    _memoryCities = const {};
    _memoryCityCounts = const {};
    _memoryMatchCount = 0;
    _hasMoreMemory = true;
    _hasMoreEvents = true;
    _nextCloudOffset = 0;
    _weatherPreloadDebounce?.cancel();
    _pendingWeatherPreloads.clear();
    _weatherPreloadAttemptedIds.clear();
    // A new scope must not wait for an old in-flight network request. Existing
    // queue callbacks retain their generation and will skip stale work.
    _weatherPreloadQueue = Future<void>.value();
    _invalidateViewModelCache();
    _modelEvent.resetForDataScope();
    _quickFilters = noRecommendationQuickFilters;
    _searchDebounce?.cancel();
    _searchDebounce = null;
    _searchController.clear();
    if (!_disposed) notifyListeners();
  }

  bool _isCurrentDataScope(int generation) =>
      !_disposed &&
      generation == _dataScopeGeneration &&
      _dataScopeKey == _currentDataScopeKey;

  bool Function() captureDataScope() {
    final generation = _dataScopeGeneration;
    final revision = auth.personalDataRevision;
    return () =>
        !auth.notifierDisposed &&
        _isCurrentDataScope(generation) &&
        auth.personalDataRevision == revision;
  }

  // A full reload supersedes paging/metadata in the same account and storage.
  bool _isCurrentEventLoad(int generation, int revision) =>
      _isCurrentDataScope(generation) && revision == _eventLoadRevision;

  ServiceEvent get serviceEvent => _serviceEvent;
  String get fromTableName => _tableName;
  ModelEvent get modelEvent => _modelEvent;
  List<EventItem> getFilteredEvents(AppLocalizations loc) =>
      _modelEvent.filterByLabels((
        free: loc.free,
        pay: loc.pay,
        outdoor: loc.outdoor,
        indoor: loc.indoor,
      ));
  bool isEventSelected(String eventId) {
    return _modelEvent.selectedEventIds.contains(eventId);
  }

  EventItem? findEventById(String id) {
    return _modelEvent.findEventById(id);
  }

  bool get showSearchPanel => _modelEvent.showSearchPanel;

  MemorySearchPanel memorySearchPanel(RouteViewScope Function() parent) =>
      MemorySearchPanel(
        visible: showSearchPanel,
        filter: _modelEvent.searchFilter,
        text: searchController,
        captureBrowseScope: () => MemorySearchPanel.dateScope(
          parent: parent(),
          controller: this,
          isCurrent: captureDataScope(),
          isVisible: () => true,
        ),
        captureDateScope: () => MemorySearchPanel.dateScope(
          parent: parent(),
          controller: this,
          isCurrent: captureDataScope(),
          isVisible: () => showSearchPanel,
        ),
        changeKeywords: updateKeywordsDebounced,
        submitKeywords: updateKeywords,
        removeTag: removeKeywordTag,
        updateStart: updateStartDate,
        updateEnd: updateEndDate,
        updateRange: updateDateRange,
      );
  ScrollController get scrollController => _scrollController;
  TextEditingController get searchController => _searchController;
  bool get isLoadingEvents => _isLoadingEvents;
  bool get hasLoadedEventsSuccessfully => _hasLoadedEventsSuccessfully;
  bool get hasLoadEventsError => _loadEventsError != null;
  int get filterRevision => _filterRevision;
  MemoryPaging get memoryPaging => (
    hasMore: _hasMoreMemory,
    loading: _isLoadingMoreMemory,
    enabled: !_isLoadingEvents && _loadEventsError == null,
    failed: _memoryLoadMoreError != null,
  );
  bool get isLoadingMoreEvents => _isLoadingMoreEvents;
  bool get hasMoreEvents => _hasMoreEvents;
  bool get recommendedPageFailed => _recommendedPageFailed;
  int get recommendedLoadedCount => _nextCloudOffset;
  bool get hasActiveSearchFilters {
    final filter = _modelEvent.searchFilter;
    return filter.keywords.isNotEmpty ||
        _quickFilters.isActive ||
        filter.startDate != null ||
        filter.endDate != null;
  }

  // ---------------------------------------------------------------------------
  // 📦 CRUD 操作
  // ---------------------------------------------------------------------------
  Future<void> saveEvent({
    EventItem? oldEvent,
    required EventItem newEvent,
    bool isNew = true,
  }) async {
    if (_disposed) return;
    _handleAuthChange();
    final generation = _dataScopeGeneration;
    final account = auth.currentAccount ?? '';
    if (!isNew && _tableName == TableNames.memoryTrace) {
      _requireMemoryOwner(oldEvent ?? newEvent);
    }
    await _serviceEvent.saveEvent(
      currentAccount: account,
      event: newEvent,
      isNew: isNew,
      tableName: _tableName,
      originalAccount: oldEvent?.account,
      originalIsApproved: oldEvent?.isApproved,
    );
    if (!_isCurrentDataScope(generation)) return;
    if (_isRecommendedContent) {
      onSubmissionSaved?.call(
        previous: isNew ? null : oldEvent,
        current: newEvent,
        attraction: _tableName == TableNames.recommendPlaces,
      );
    }
    if (isNew &&
        (_tableName == TableNames.calendarEvents ||
            _tableName == TableNames.memoryTrace)) {
      if (auth.preferredStorage == DataStorageLocation.local) {
        await auth.refreshSubscriptionResource(_tableName);
      } else {
        await auth.refreshSubscriptionUsage();
      }
    }
  }

  // ✅ 刪除事件，並更新列表與通知 UI
  Future<EventDeletionResult?> deleteEvent(EventItem event) async {
    if (_disposed) return null;
    _handleAuthChange();
    final generation = _dataScopeGeneration;
    final account = auth.currentAccount ?? '';
    if (_tableName == TableNames.memoryTrace) _requireMemoryOwner(event);
    await _serviceEvent.deleteEvent(
      currentAccount: account,
      event: event,
      tableName: _tableName,
    );
    const deleted = EventDeletionResult();
    if (!_isCurrentDataScope(generation)) return deleted;
    if (_isRecommendedContent) {
      onSubmissionDeleted?.call(
        previous: event,
        attraction: _tableName == TableNames.recommendPlaces,
      );
    }
    if (_tableName == TableNames.memoryTrace) {
      // Drop every pre-delete page/append response before publishing the row
      // change. The foreground refresh retains the existing filtered window.
      _eventLoadRevision++;
      _isLoadingMoreMemory = false;
    }
    _modelEvent
      ..removeEvent(event)
      ..markRemoved(event.id);
    _invalidateViewModel(event.id);
    if (!_disposed) notifyListeners();
    if (!_isCurrentDataScope(generation)) return deleted;
    if (_tableName == TableNames.memoryTrace) {
      unawaited(refreshMemory());
      unawaited(retryMemoryUsage());
    } else if (_tableName == TableNames.calendarEvents) {
      await auth.refreshSubscriptionUsage();
    }
    return deleted;
  }

  Future<void> retryMemoryUsage() async {
    if (_tableName != TableNames.memoryTrace ||
        auth.preferredStorage != DataStorageLocation.cloud) {
      return;
    }
    final generation = _dataScopeGeneration;
    if (!_isCurrentDataScope(generation)) return;
    final request = ++_memoryUsageRevision;
    var failed = false;
    try {
      await auth.refreshSubscriptionUsage();
      failed = auth.subscription.status == 'verification_unavailable';
    } catch (error, stackTrace) {
      failed = true;
      logger.w(
        'Could not refresh memory usage',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (_isCurrentDataScope(generation) && request == _memoryUsageRevision) {
      _memoryUsageRefreshFailed = failed;
      notifyListeners();
    }
  }

  Future<RecommendationReportDetail?> readApprovalMaterials(EventItem event) =>
      _serviceEvent.readApprovalMaterials(
        eventId: event.id,
        tableName: _tableName,
      );

  Future<void> approveEvent({
    required EventItem event,
    required String version,
    required RecommendationMaterialReview review,
  }) async {
    if (_disposed) return;
    _handleAuthChange();
    final generation = _dataScopeGeneration;
    await _serviceEvent.approvalEvent(
      eventId: event.id,
      tableName: _tableName,
      version: version,
      review: review,
    );
    if (!_isCurrentDataScope(generation)) return;
    event.isApproved = true;
    _invalidateViewModel(event.id);
    if (!_disposed) notifyListeners();
  }

  bool canUnpublishSubmission(EventItem event) {
    final account = auth.currentAccount?.trim().toLowerCase();
    final row = findEventById(event.id) ?? event;
    return !_disposed &&
        _isRecommendedContent &&
        auth.isLoggedIn &&
        !auth.isAnonymous &&
        !auth.isOfflineUnlocked &&
        !auth.accountVerificationBlocked &&
        account != null &&
        account.isNotEmpty &&
        account == row.account?.trim().toLowerCase() &&
        row.isApproved;
  }

  final _unpublishing = <(int, String)>{};
  bool isUnpublishingSubmission(String id) =>
      _unpublishing.contains((_dataScopeGeneration, id));

  Future<bool> unpublishSubmission(EventItem event) async {
    _handleAuthChange();
    if (!canUnpublishSubmission(event)) return false;
    final generation = _dataScopeGeneration;
    final key = (generation, event.id);
    if (!_unpublishing.add(key)) return false;
    try {
      notifyListeners();
      if (!_isCurrentDataScope(generation) || !canUnpublishSubmission(event)) {
        return false;
      }
      await _serviceEvent.unpublishOwnRecommendation(
        tableName: _tableName,
        eventId: event.id,
        account: auth.currentAccount!,
      );
      if (!_isCurrentDataScope(generation)) return false;
      // A page read started before the mutation must not restore the badge.
      _eventLoadRevision++;
      _eventLoads = RefreshRequestCoordinator();
      _isLoadingEvents = _isLoadingMoreEvents = false;
      final row = findEventById(event.id) ?? event;
      final previous = row.copyWith();
      row
        ..isApproved = false
        ..reviewedCover = false;
      event
        ..isApproved = false
        ..reviewedCover = false;
      _invalidateViewModel(event.id);
      notifyListeners();
      if (_isCurrentDataScope(generation)) {
        onSubmissionSaved?.call(
          previous: previous,
          current: row,
          attraction: _tableName == TableNames.recommendPlaces,
        );
      }
      return true;
    } finally {
      _unpublishing.remove(key);
      if (_isCurrentDataScope(generation)) notifyListeners();
    }
  }

  void _invalidateViewModelCache() {
    _viewModelCache.clear();
  }

  void _invalidateViewModel(String eventId) {
    _viewModelCache.invalidate(eventId);
  }

  bool canDelete({required String account, bool isApproved = false}) {
    if (_tableName == TableNames.memoryTrace) {
      return auth.currentAccount == account;
    }
    final isRecommendedContent =
        _tableName == TableNames.recommendEvents ||
        _tableName == TableNames.recommendPlaces;
    if (isRecommendedContent && isApproved && !auth.isSysAdmin) {
      return false;
    }
    return auth.currentAccount == account || auth.isSysAdmin;
  }

  Future<void> likeEvent(EventItem event) =>
      _changePreference(event, EventPreferenceAction.like);

  Future<void> dislikeEvent(EventItem event) =>
      _changePreference(event, EventPreferenceAction.dislike);

  Future<void> _changePreference(
    EventItem event,
    EventPreferenceAction action,
  ) async {
    if (_disposed) return;
    _handleAuthChange();
    final generation = _dataScopeGeneration;
    final account = auth.currentAccount;
    if (account == null ||
        account.isEmpty ||
        !_isCurrentDataScope(generation)) {
      return;
    }
    final requestKey = '$generation|${event.id}';
    if (!_pendingPreferences.add(requestKey)) return;
    final previous = ModelEventPreference.fromEvent(event);
    final updated = previous.toggle(action);
    updated.applyTo(event);
    _sortRecommendedContent();
    _invalidateViewModel(event.id);
    if (!_disposed) notifyListeners();
    // A synchronous listener can switch accounts while publishing the change.
    try {
      if (!_isCurrentDataScope(generation)) return;
      // Persist the requested snapshot, not a mutable card that may change later.
      // The database saves preferences and adjusts both counters atomically.
      await _serviceEvent.updateLikeEvent(
        event: event.copyWith(
          newIsLike: updated.isLike,
          newIsDislike: updated.isDislike,
        ),
        account: account,
        tableName: _tableName,
      );
    } catch (_) {
      if (!_isCurrentDataScope(generation)) rethrow;
      previous.applyTo(event);
      _sortRecommendedContent();
      _invalidateViewModel(event.id);
      if (!_disposed) notifyListeners();
      rethrow;
    } finally {
      _pendingPreferences.remove(requestKey);
    }
  }

  bool get _isRecommendedContent =>
      _tableName == TableNames.recommendEvents ||
      _tableName == TableNames.recommendPlaces;

  void _sortRecommendedContent() {
    if (!_isRecommendedContent) return;
    _modelEvent.sortRecommendedContent(
      isEvent: _tableName == TableNames.recommendEvents,
    );
  }

  // ✅ 建立單筆事件控制器
  ControllerPageEventAdd createAddController({
    EventItem? existingEvent,
    EventItem? templateEvent,
    DateTime? initialDate,
  }) {
    return ControllerPageEventAdd(
      auth: auth,
      tableName: _tableName,
      existingEvent: existingEvent,
      templateEvent: templateEvent,
      initialDate: initialDate,
    );
  }

  // ---------------------------------------------------------------------------
  // 🔁 事件編輯 / 同步 UI
  // ---------------------------------------------------------------------------
  Future<void> onEditEvent({
    required EventItem event,
    required EventItem? updatedEvent,
  }) async {
    if (updatedEvent == null || _disposed) return;
    if (_tableName == TableNames.memoryTrace) {
      _invalidateViewModel(event.id);
      await loadEvents(force: true);
      return;
    }
    _modelEvent.updateEvent(updatedEvent);
    _sortRecommendedContent();
    _invalidateViewModel(event.id);
    if (updatedEvent.id != event.id) {
      _invalidateViewModel(updatedEvent.id);
    }
    if (!_disposed) notifyListeners();
    if (_eventLoads.isRunning || _isLoadingMoreEvents || _isLoadingMoreMemory) {
      await loadEvents(force: true);
    }
  }

  void onCreateEvent(EventItem event) {
    if (_disposed || !_isRecommendedContent) return;
    _modelEvent.appendRecommendedEvents([
      event,
    ], isEvent: _tableName == TableNames.recommendEvents);
    _invalidateViewModel(event.id);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // 🔄 資料轉移（跨 Table）
  // ---------------------------------------------------------------------------
  // ✅ Checkbox 點擊事件處理
  Future<bool> handleEventCheckboxIsAlreadyAdd(EventItem event) async {
    // 先更新 UI
    toggleEventSelection(event.id, true);

    return await _serviceEventTransfer.toggleEventTransferIsAlreadyAdd(
      event: event,
      toTableName: _toTableName!,
    );
  }

  Future<EventItem?> handleEventCheckboxTransfer(
    bool isChecked,
    bool isAlreadyAdded,
    EventItem event,
  ) async {
    final targetEvent = await _serviceEventTransfer.toggleEventTransfer(
      isChecked: isChecked,
      isAlreadyAdded: isAlreadyAdded,
      event: event,
      fromTableName: _tableName,
      toTableName: _toTableName!,
    );
    _modelEvent.toggleEventSelection(event.id, targetEvent != null);
    if (targetEvent != null && _toTableName == TableNames.calendarEvents) {
      await auth.refreshSubscriptionUsage();
      // 🔹 呼叫 function 更新資料庫
      await tracking.incrementEventCounter(
        eventId: event.id,
        eventName: event.name, // 或者用 eventViewModel.name
        column: 'saves',
      ); //收藏到行事曆
      _invalidateViewModel(event.id);
    }
    if (!_disposed) notifyListeners();
    return targetEvent;
  }

  // ---------------------------------------------------------------------------
  // 🔍 搜尋與篩選控制
  // ---------------------------------------------------------------------------
  void toggleEventSelection(String eventId, bool isSelected) {
    if (_disposed ||
        _modelEvent.selectedEventIds.contains(eventId) == isSelected) {
      return;
    }
    _modelEvent.toggleEventSelection(eventId, isSelected);
    if (!_disposed) notifyListeners();
  }

  void updateKeywords(String? keywords) {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    _modelEvent.updateSearchKeywords(keywords);
    _filterRevision++;
    _reloadMemoryFilters();

    if (keywords == null || keywords.isEmpty) {
      _searchController.clear();
      if (!_disposed) notifyListeners();
      return;
    }

    if (!_disposed) notifyListeners();
    return;
  }

  void updateKeywordsDebounced(String keywords) {
    _searchDebounce?.cancel();
    if (keywords.isEmpty) {
      updateKeywords(null);
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
      _searchDebounce = null;
      updateKeywords(keywords);
    });
  }

  void removeKeywordTag(String tag) {
    final keywords = _modelEvent.searchFilter.tags
        .where((item) => item != tag)
        .join(' ');
    _searchController.text = keywords;
    updateKeywords(keywords.isEmpty ? null : keywords);
  }

  void clearSearchFilters() {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    _modelEvent.clearSearchAll();
    _quickFilters = noRecommendationQuickFilters;
    _searchController.clear();
    _filterRevision++;
    _memoryCities = const {};
    _reloadMemoryFilters();
    if (!_disposed) notifyListeners();
  }

  void updateStartDate(DateTime? startDate) {
    if (_disposed) return;
    if (!_modelEvent.updateStartDate(startDate)) return;
    _filterRevision++;
    _reloadMemoryFilters();
    if (!_disposed) notifyListeners();
  }

  void updateDateRange(DateTime? start, DateTime? end) {
    if (_disposed) return;
    final filter = _modelEvent.searchFilter;
    if (filter.startDate == start && filter.endDate == end) return;
    _modelEvent.updateStartDate(start);
    _modelEvent.updateEndDate(end);
    _filterRevision++;
    _reloadMemoryFilters();
    notifyListeners();
  }

  void updateEndDate(DateTime? endDate) {
    if (_disposed) return;
    if (!_modelEvent.updateEndDate(endDate)) return;
    _filterRevision++;
    _reloadMemoryFilters();
    if (!_disposed) notifyListeners();
  }

  final _viewModelCache = ModelEventViewCache();

  EventViewModel buildViewModel({
    required EventItem event,
    required AppLocalizations loc,
  }) {
    return _viewModelCache.build(
      event: event,
      canDelete: canDelete(
        account: event.account ?? '',
        isApproved: event.isApproved,
      ),
      loc: loc,
      tableName: _tableName,
    );
  }

  /// Own page-entry orchestration here rather than in individual views.
  Future<void> initializePage({bool autoRefreshPublicEvents = false}) {
    _handleAuthChange();
    if (_disposed) return Future<void>.value();
    final pending = _pageInitialization;
    if (pending != null) return pending;
    final generation = _dataScopeGeneration;
    final completion = Completer<void>();
    final operation = completion.future;
    _pageInitialization = operation;
    unawaited(
      _initializePage(generation, autoRefreshPublicEvents).then(
        (_) {
          if (identical(_pageInitialization, operation)) {
            _pageInitialization = null;
          }
          completion.complete();
        },
        onError: (Object error, StackTrace stackTrace) {
          if (identical(_pageInitialization, operation)) {
            _pageInitialization = null;
          }
          completion.completeError(error, stackTrace);
        },
      ),
    );
    return operation;
  }

  Future<void> _initializePage(int generation, bool autoRefresh) async {
    await loadEvents();
    if (!_isCurrentDataScope(generation)) return;
    await checkPublicEventsUpdatedToday();
    if (!_isCurrentDataScope(generation)) return;
    if (autoRefresh && canRefreshPublicEvents) await refreshPublicEvents();
  }

  List<EventItem> _acceptCloudPage(List<EventItem> rows, {int offset = 0}) {
    final page = ModelEventPage.fromRows(
      rows,
      pageSize: _cloudPageSize,
      offset: offset,
    );
    _hasMoreEvents = page.hasMore;
    _nextCloudOffset = page.nextOffset;
    return page.events;
  }

  void configureMemoryBrowser(EventSearchLabels labels) {
    final previous = _memoryBrowserLabels;
    if (_tableName != TableNames.memoryTrace || previous == labels) return;
    _memoryBrowserLabels = labels;
    if (previous != null && _modelEvent.searchFilter.keywords.isNotEmpty) {
      _reloadMemoryFilters();
    }
  }

  void selectMemoryCity(String? city) => selectMemoryCities({?city});

  void selectMemoryCities(Set<String> cities) {
    if (_tableName != TableNames.memoryTrace ||
        (_memoryCities.length == cities.length &&
            _memoryCities.containsAll(cities))) {
      return;
    }
    _memoryCities = Set.unmodifiable(cities);
    _reloadMemoryFilters();
  }

  void _reloadMemoryFilters() {
    if (_disposed || _tableName != TableNames.memoryTrace) return;
    _hasLoadedEventsSuccessfully = false;
    _modelEvent.setProgressiveEvents(const []);
    _hasMoreMemory = false;
    _memoryLoadMoreError = null;
    _nextCloudOffset = 0;
    _memoryCityCounts = const {};
    _memoryMatchCount = 0;
    unawaited(loadEvents(force: true));
  }

  Future<MemoryBrowserPage> _readMemoryBrowser({
    required int offset,
    int? limit,
  }) async {
    final owner = auth.currentAccount;
    if (owner == null || owner.isEmpty) {
      return (
        events: const <EventItem>[],
        cities: const <String, int>{},
        total: 0,
        hasMore: false,
      );
    }
    final filter = _modelEvent.searchFilter;
    return _serviceEvent.browseMemories(
      owner: owner,
      storage: auth.preferredStorage,
      labels:
          _memoryBrowserLabels ?? (free: '', pay: '', outdoor: '', indoor: ''),
      keywords: filter.keywords,
      from: filter.startDate,
      to: filter.endDate,
      city: memoryCity,
      cities: _memoryCities.length > 1 ? _memoryCities : null,
      limit: limit ?? _cloudPageSize,
      offset: offset,
    );
  }

  Future<void> refreshMemory() => loadEvents(force: true);

  EditorSaveResult memoryEditorFeedback(EventItem saved, {String? originalId}) {
    if (originalId != null) _invalidateViewModel(originalId);
    final scope = captureDataScope();
    (String, DateTime?, DateTime?, Set<String>, EventSearchLabels?) filters() {
      final filter = _modelEvent.searchFilter;
      return (
        filter.keywords,
        filter.startDate,
        filter.endDate,
        _memoryCities,
        _memoryBrowserLabels,
      );
    }

    final (keywords, from, to, cities, labels) = filters();
    final captured = (keywords, from, to, cities, labels);
    final lookup = ModelOfflineMemorySearch(
      keywords: keywords,
      start: from,
      end: to,
      labels: labels ?? (free: '', pay: '', outdoor: '', indoor: ''),
    );
    return EditorSaveResult(
      isCurrent: () => scope() && filters() == captured,
      outsideFilter: !lookup.matchesSavedMemory(saved, cities: cities),
      issues: () async {
        final issue = await editorSaveReadIssue(
          isCurrent: () => scope() && filters() == captured,
          read: () async {
            await refreshMemory();
            return !hasLoadEventsError;
          },
        );
        return [?issue];
      }(),
    );
  }

  Future<void> loadEvents({bool force = false}) {
    if (_disposed) return Future<void>.value();
    _handleAuthChange();
    if (force && _eventLoads.isRunning) _eventLoadRevision++;
    final generation = _dataScopeGeneration;
    return _eventLoads.run(() async {
      if (!_isCurrentDataScope(generation)) return;
      await _loadEvents();
    }, force: force);
  }

  Future<void> _loadEvents() async {
    if (_disposed) return;
    final generation = _dataScopeGeneration;
    final revision = ++_eventLoadRevision;
    _isLoadingMoreMemory = false;
    _memoryLoadMoreError = null;
    _isLoadingMoreEvents = false;
    _isLoadingEvents = true;
    _loadEventsError = null;
    if (!_disposed) notifyListeners();

    try {
      if (!_isCurrentEventLoad(generation, revision)) return;
      final isMemoryTrace = _tableName == TableNames.memoryTrace;
      List<EventItem> loadedEvents;
      if (isMemoryTrace) {
        final retainedCount = _nextCloudOffset > _cloudPageSize
            ? _nextCloudOffset
            : _cloudPageSize;
        final page = await _readMemoryBrowser(
          offset: 0,
          limit: retainedCount.clamp(1, 50),
        );
        if (!_isCurrentEventLoad(generation, revision)) return;
        final refreshed = <EventItem>[...page.events];
        var hasMore = page.hasMore;
        // The first RPC already covers the requested range up to its cap.
        // Only chain reads when restoring a range larger than that cap.
        while (hasMore &&
            refreshed.length >= 50 &&
            refreshed.length < retainedCount) {
          final next = await _readMemoryBrowser(
            offset: refreshed.length,
            limit: (retainedCount - refreshed.length).clamp(1, 50),
          );
          if (!_isCurrentEventLoad(generation, revision)) return;
          refreshed.addAll(next.events);
          hasMore = next.hasMore && next.events.isNotEmpty;
        }
        _memoryCityCounts = page.cities;
        _memoryMatchCount = page.total;
        _hasMoreMemory = hasMore;
        _nextCloudOffset = refreshed.length;
        loadedEvents = refreshed;
      } else {
        final list = await _serviceEvent.getEvents(
          tableName: _tableName,
          inputUser: auth.currentAccount,
          storageLocation: auth.preferredStorage,
          limit: _isRecommendedContent ? _cloudPageSize + 1 : null,
          shouldContinue: () => _isCurrentEventLoad(generation, revision),
        );
        if (!_isCurrentEventLoad(generation, revision)) return;
        loadedEvents = list ?? [];
        if (_isRecommendedContent) {
          loadedEvents = _acceptCloudPage(loadedEvents);
          _recommendedPageFailed = false;
        } else {
          _hasMoreEvents = false;
          _nextCloudOffset = 0;
        }
      }
      if (isMemoryTrace) {
        _modelEvent.setProgressiveEvents(loadedEvents);
      } else {
        _modelEvent.setEvents(loadedEvents);
      }
      _hasLoadedEventsSuccessfully = true;
      _sortRecommendedContent();
      if (isMemoryTrace) _modelEvent.sortMemoryEvents();

      // ✅ STOP UI card 不再觸發 weather
      if (isMemoryTrace) {
        _viewModelCache.retainEvents(loadedEvents);
      } else {
        _invalidateViewModelCache();
      }
    } catch (error, stackTrace) {
      if (!_isCurrentEventLoad(generation, revision)) return;
      _loadEventsError = error;
      logger.e(
        'loadEvents failed for $_tableName',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (_isCurrentEventLoad(generation, revision)) {
        _isLoadingEvents = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreMemoryEvents() async {
    if (_disposed) return;
    _handleAuthChange();
    if (_tableName != TableNames.memoryTrace ||
        _isLoadingEvents ||
        _isLoadingMoreMemory ||
        _loadEventsError != null ||
        !_hasMoreMemory) {
      return;
    }
    final generation = _dataScopeGeneration;
    final revision = _eventLoadRevision;
    _isLoadingMoreMemory = true;
    _memoryLoadMoreError = null;
    if (!_disposed) notifyListeners();
    try {
      if (!_isCurrentEventLoad(generation, revision)) return;
      final page = await _readMemoryBrowser(offset: _nextCloudOffset);
      if (!_isCurrentEventLoad(generation, revision)) return;
      _modelEvent.appendMemoryEvents(page.events);
      _nextCloudOffset += page.events.length;
      _hasMoreMemory = page.hasMore && page.events.isNotEmpty;
    } catch (error, stackTrace) {
      if (_isCurrentEventLoad(generation, revision)) {
        logger.e(
          'Memory load-more failed',
          error: error,
          stackTrace: stackTrace,
        );
        _memoryLoadMoreError = error;
      }
    } finally {
      if (_isCurrentEventLoad(generation, revision)) {
        _isLoadingMoreMemory = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMoreRecommendedEvents() async {
    if (_disposed) return;
    _handleAuthChange();
    if (_isLoadingEvents ||
        !_isRecommendedContent ||
        _isLoadingMoreEvents ||
        !_hasMoreEvents) {
      return;
    }
    final generation = _dataScopeGeneration;
    final revision = _eventLoadRevision;
    _isLoadingMoreEvents = true;
    _recommendedPageFailed = false;
    if (!_disposed) notifyListeners();
    try {
      if (!_isCurrentEventLoad(generation, revision)) return;
      var nextPage =
          await _serviceEvent.getEvents(
            tableName: _tableName,
            inputUser: auth.currentAccount,
            storageLocation: auth.preferredStorage,
            limit: _cloudPageSize + 1,
            offset: _nextCloudOffset,
            shouldContinue: () => _isCurrentEventLoad(generation, revision),
          ) ??
          [];
      if (!_isCurrentEventLoad(generation, revision)) return;
      nextPage = _acceptCloudPage(nextPage, offset: _nextCloudOffset);
      _modelEvent.appendRecommendedEvents(
        nextPage,
        isEvent: _tableName == TableNames.recommendEvents,
      );
      // Appending preserves existing event instances; their cached models
      // remain valid. Replaced rows, locale and permission changes are checked
      // by the cache, while full reloads still explicitly clear it.
    } catch (error, stackTrace) {
      if (!_isCurrentEventLoad(generation, revision)) return;
      _recommendedPageFailed = true;
      logger.e(
        'Loading the next recommendation page failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (_isCurrentEventLoad(generation, revision)) {
        _isLoadingMoreEvents = false;
        notifyListeners();
      }
    }
  }

  void preloadWeatherForEvent(EventViewModel event) {
    if (_disposed ||
        usesDeviceMemories ||
        _dataScopeKey != _currentDataScopeKey) {
      return;
    }
    if (!_weatherPreloadAttemptedIds.add(event.id)) return;
    _pendingWeatherPreloads[event.id] = event;
    _weatherPreloadDebounce?.cancel();
    _weatherPreloadDebounce = Timer(
      const Duration(milliseconds: 80),
      _flushWeatherPreloads,
    );
  }

  void _flushWeatherPreloads() {
    if (_disposed || _pendingWeatherPreloads.isEmpty) return;
    final generation = _dataScopeGeneration;
    final events = _pendingWeatherPreloads.values.toList(growable: false);
    _pendingWeatherPreloads.clear();
    _weatherPreloadQueue = _weatherPreloadQueue
        .then((_) => _preloadWeatherForEvents(events, generation))
        .catchError((_) {});
  }

  Future<void> _preloadWeatherForEvents(
    List<EventViewModel> events,
    int generation,
  ) async {
    if (usesDeviceMemories || !_isCurrentDataScope(generation)) return;
    final requested = await _serviceWeather.preloadWeatherBatch(
      events,
      tableName: _tableName,
      shouldContinue: () => _isCurrentDataScope(generation),
    );
    if (requested && _isCurrentDataScope(generation)) notifyListeners();
  }

  // ------------------ controller event card ------------------
  bool get usesDeviceMemories =>
      _tableName == TableNames.memoryTrace &&
      auth.preferredStorage == DataStorageLocation.local;

  // ------------------ Public ------------------
  List<EventWeather>? getForecast({required String locationDisplay}) {
    return _serviceWeather.getForecast(locationDisplay: locationDisplay);
  }

  Future<bool> onOpenLink(
    EventViewModel event, {
    EventViewModel? source,
  }) async {
    if (notifierDisposed || usesDeviceMemories) return false;
    return tracking.openEventLink(
      eventId: event.id,
      eventName: event.name,
      url: (source ?? event).masterUrl,
    );
  }

  Future<bool> onOpenMap(EventViewModel event) async {
    if (notifierDisposed || usesDeviceMemories) return false;
    return tracking.openEventMap(
      eventId: event.id,
      eventName: event.name,
      city: event.event.city,
      location: event.event.location,
    );
  }

  bool _isRefreshingPublicEvents = false;
  bool get isRefreshingPublicEvents => _isRefreshingPublicEvents;
  bool _publicEventsUpdatedToday = false;
  bool _publicEventsRefreshRunning = false;
  bool get publicEventsRefreshRunning => _publicEventsRefreshRunning;
  PublicEventRefreshSummary _lastPublicEventRefreshSummary =
      const PublicEventRefreshSummary.empty();
  PublicEventRefreshSummary _publicEventRefreshFeedback =
      const PublicEventRefreshSummary.empty();
  PublicEventRefreshSummary get publicEventRefreshFeedback =>
      _isSignedInForPublicRefresh
      ? _publicEventRefreshFeedback
      : const PublicEventRefreshSummary.empty();
  PublicEventRefreshSummary get lastPublicEventRefreshSummary =>
      _isSignedInForPublicRefresh
      ? _lastPublicEventRefreshSummary
      : const PublicEventRefreshSummary.empty();
  bool _hasCheckedPublicEventsUpdate = false;

  bool get _isSignedInForPublicRefresh =>
      auth.isSysAdmin &&
      auth.isLoggedIn &&
      !auth.isAnonymous &&
      (auth.currentAccount?.isNotEmpty ?? false);

  bool get canRefreshPublicEvents {
    return EventRefreshPolicy.canRefresh(
      tableName: _tableName,
      isSignedIn: _isSignedInForPublicRefresh,
      hasCheckedUpdate: _hasCheckedPublicEventsUpdate,
      updatedToday: _publicEventsUpdatedToday,
      isRunning: _publicEventsRefreshRunning,
    );
  }

  Future<void> checkPublicEventsUpdatedToday() async {
    if (_tableName != TableNames.recommendEvents ||
        !_isSignedInForPublicRefresh ||
        _disposed) {
      return;
    }
    final generation = _dataScopeGeneration;
    _beginPublicEventServiceOperation();
    try {
      final status = await _serviceEventPublic.getRefreshStatus();
      if (!_isCurrentDataScope(generation)) return;
      _publicEventsUpdatedToday = status.updated;
      _publicEventsRefreshRunning = status.running;
    } catch (error, stackTrace) {
      if (!_isCurrentDataScope(generation)) return;
      logger.e(
        'checkPublicEventsUpdatedToday failed',
        error: error,
        stackTrace: stackTrace,
      );
      _publicEventsUpdatedToday = false;
      _publicEventsRefreshRunning = false;
    } finally {
      _endPublicEventServiceOperation();
    }
    _hasCheckedPublicEventsUpdate = true;
    if (!_disposed) notifyListeners();
  }

  Future<bool> refreshPublicEvents() async {
    if (!canRefreshPublicEvents || _isRefreshingPublicEvents || _disposed) {
      return false;
    }

    _isRefreshingPublicEvents = true;
    _publicEventRefreshFeedback = const PublicEventRefreshSummary.empty();
    var summary = _publicEventRefreshFeedback;
    final generation = _dataScopeGeneration;
    _beginPublicEventServiceOperation();
    notifyListeners();
    try {
      final execution = await _serviceEventPublic.fetchAndSaveAllEvents(
        onSummary: (result) => summary = result,
      );
      if (!_isCurrentDataScope(generation)) return false;
      if (execution == PublicEventRefreshExecution.running) {
        _publicEventsRefreshRunning = true;
        _hasCheckedPublicEventsUpdate = true;
        return false;
      }
      await loadEvents(force: true);
      if (!_isCurrentDataScope(generation)) return false;
      if (_loadEventsError case final Object error) throw error;
      final status = await _serviceEventPublic.getRefreshStatus();
      if (!_isCurrentDataScope(generation)) return false;
      _publicEventsUpdatedToday = status.updated;
      _publicEventsRefreshRunning = status.running;
      _hasCheckedPublicEventsUpdate = true;
      if (!_disposed) notifyListeners();
      return _publicEventsUpdatedToday;
    } catch (error, stackTrace) {
      if (!_isCurrentDataScope(generation)) return false;
      logger.e(
        'refreshPublicEvents failed',
        error: error,
        stackTrace: stackTrace,
      );
      // Keep the action available after a failed batch or a lost finalize
      // response. The server still prevents concurrent work and expires stale
      // locks after its configured timeout.
      _publicEventsUpdatedToday = false;
      _publicEventsRefreshRunning = false;
      _hasCheckedPublicEventsUpdate = true;
      return false;
    } finally {
      _endPublicEventServiceOperation();
      if (_isCurrentDataScope(generation)) {
        _publicEventRefreshFeedback = summary;
        if (summary.hasAttempts) _lastPublicEventRefreshSummary = summary;
        _isRefreshingPublicEvents = false;
        notifyListeners();
      }
    }
  }

  void _beginPublicEventServiceOperation() {
    _publicEventServiceOperations++;
  }

  void _endPublicEventServiceOperation() {
    if (_publicEventServiceOperations > 0) {
      _publicEventServiceOperations--;
    }
    _closePublicEventServiceIfIdle();
  }

  void _closePublicEventServiceIfIdle() {
    if (!_disposed ||
        !_ownsServiceEventPublic ||
        _publicEventServiceClosed ||
        _publicEventServiceOperations > 0) {
      return;
    }
    _publicEventServiceClosed = true;
    _serviceEventPublic.close();
  }

  bool _disposed = false;
  @override
  void dispose() {
    _disposed = true;
    auth.removeListener(_handleAuthChange);
    _searchDebounce?.cancel();
    _weatherPreloadDebounce?.cancel();
    _pendingWeatherPreloads.clear();
    _closePublicEventServiceIfIdle();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
