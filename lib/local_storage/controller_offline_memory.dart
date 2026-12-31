import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/memory_trace/controller_memory_opening.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/memory_trace/model_memory_paging.dart';
import 'package:life_pilot/memory_trace/model_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart'
    show RouteViewScope;

typedef _MemoryScope = ({
  String keywords,
  DateTime? start,
  DateTime? end,
  Set<String> cities,
  EventSearchLabels? labels,
});

class ControllerOfflineMemory extends SafeChangeNotifier {
  final detailOpening = ControllerMemoryOpening();
  final editorOpening = ControllerMemoryOpening();
  ControllerOfflineMemory(this.records) {
    records.access.addListener(_accessChanged);
  }
  final ControllerOfflineRecords records;
  final search = ModelEvent();
  final textController = TextEditingController();
  EventSearchLabels? _labels;
  Timer? _debounce;
  int _generation = 0;
  int _actionRevision = 0;
  int _offset = 0;
  bool _started = false;
  bool loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  Object? error;
  Object? _loadMoreError;
  _MemoryScope? _publishedScope;
  MemoryPaging get paging => (
    hasMore: _hasMore,
    loading: _loadingMore,
    enabled: !loading && error == null,
    failed: _loadMoreError != null,
  );
  bool get hasSnapshot => _publishedScope != null;
  List<EventItem> events = const [];
  Map<String, int> cityCounts = const {};
  int totalMatches = 0;
  Set<String> _selectedCities = const {};
  Set<String> get selectedCities => _selectedCities;
  String? get selectedCity =>
      _selectedCities.length == 1 ? _selectedCities.first : null;

  bool get hasFilters =>
      search.searchFilter.tags.isNotEmpty ||
      search.searchFilter.startDate != null ||
      search.searchFilter.endDate != null ||
      _selectedCities.isNotEmpty;

  MemorySearchPanel memorySearchPanel(RouteViewScope Function() parent) =>
      MemorySearchPanel(
        visible: search.showSearchPanel,
        filter: search.searchFilter,
        text: textController,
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
          isVisible: () => search.showSearchPanel,
        ),
        changeKeywords: changeKeywords,
        submitKeywords: submitKeywords,
        removeTag: removeTag,
        updateStart: updateStart,
        updateEnd: updateEnd,
        updateRange: updateRange,
      );

  void selectCity(String? city) => selectCities({?city});

  void selectCities(Set<String> cities) {
    if (_selectedCities.length == cities.length &&
        _selectedCities.containsAll(cities)) {
      return;
    }
    _selectedCities = Set.unmodifiable(cities);
    unawaited(refresh());
  }

  void open(EventSearchLabels labels) {
    _labels = labels;
    unawaited(refresh());
  }

  void configure(EventSearchLabels labels) {
    final changed = _labels != labels;
    _labels = labels;
    if (!_started || changed && hasFilters) unawaited(refresh());
  }

  void toggleSearch() {
    search.setSearchPanelVisible(!search.showSearchPanel);
    notifyListeners();
  }

  void openSearch() {
    if (search.showSearchPanel) return;
    toggleSearch();
  }

  void changeKeywords(String text) {
    _debounce?.cancel();
    if (text.isEmpty) {
      submitKeywords(null);
    } else {
      _debounce = Timer(
        const Duration(milliseconds: 280),
        () => submitKeywords(text),
      );
    }
  }

  void submitKeywords(String? text) {
    _debounce?.cancel();
    final value = text?.trim() ?? '';
    if (textController.text != value) {
      textController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    if (search.searchFilter.keywords == value) return;
    search.updateSearchKeywords(value);
    unawaited(refresh());
  }

  void removeTag(String tag) => submitKeywords(
    search.searchFilter.tags.where((word) => word != tag).join(' '),
  );

  void updateStart(DateTime? value) {
    if (search.updateStartDate(value)) unawaited(refresh());
  }

  void updateEnd(DateTime? value) {
    if (search.updateEndDate(value)) unawaited(refresh());
  }

  void updateRange(DateTime? start, DateTime? end) {
    final filter = search.searchFilter;
    if (filter.startDate == start && filter.endDate == end) return;
    search.updateStartDate(start);
    search.updateEndDate(end);
    unawaited(refresh());
  }

  void clear() {
    _debounce?.cancel();
    textController.clear();
    search.clearSearchAll();
    _selectedCities = const {};
    unawaited(refresh());
  }

  Future<void> refresh() => _read(append: false);

  EditorSaveResult memoryEditorFeedback(EventItem saved) {
    final scope = captureDataScope();
    (String, DateTime?, DateTime?, Set<String>, EventSearchLabels?) filters() {
      final filter = search.searchFilter;
      return (
        filter.keywords,
        filter.startDate,
        filter.endDate,
        _selectedCities,
        _labels,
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
            await refresh();
            return error == null;
          },
        );
        return [?issue];
      }(),
    );
  }

  EventCopyRefresh refreshAfterCopy(bool Function() isCurrent) =>
      EventCopyRefresh(isCurrent, [
        () async {
          await refresh();
          if (error != null) throw StateError('Copy list refresh failed');
        },
      ]);
  Future<void> loadMore() => _read(append: true);

  Future<EventDeletionResult> deleteMemory(String id) async {
    final current = captureDataScope();
    await records.delete(OfflineRecordKind.memories, id);
    const deleted = EventDeletionResult();
    if (!current()) return deleted;
    // Any older page may still contain the deleted row.
    _generation++;
    _loadingMore = false;
    events = List.unmodifiable(events.where((event) => event.id != id));
    notifyListeners();
    if (current()) unawaited(refresh());
    return deleted;
  }

  /// A committed cleanup makes even a hidden list's snapshot obsolete.
  /// Keep the filters so re-entering the page starts with the same selection.
  void invalidateAfterCleanup() {
    if (notifierDisposed || !_active) return;
    if (_debounce?.isActive == true) {
      search.updateSearchKeywords(textController.text.trim());
    }
    _debounce?.cancel();
    _generation++;
    _actionRevision++;
    _clearSnapshot();
    loading = _loadingMore = false;
    error = _loadMoreError = null;
    notifyListeners();
  }

  bool get _active => identical(records.access.active, records.profile);

  bool Function() captureDataScope() {
    final revision = _actionRevision;
    return () =>
        !notifierDisposed &&
        _active &&
        records.profile.validAt(DateTime.now()) &&
        _actionRevision == revision;
  }

  void _clearSnapshot() {
    _publishedScope = null;
    _offset = 0;
    events = const [];
    cityCounts = const {};
    totalMatches = 0;
    _hasMore = false;
  }

  void _accessChanged() {
    if (_active || notifierDisposed) return;
    _generation++;
    _actionRevision++;
    _debounce?.cancel();
    textController.clear();
    search.clearSearchAll();
    search.setSearchPanelVisible(false);
    _selectedCities = const {};
    _started = false;
    _clearSnapshot();
    loading = _loadingMore = false;
    error = _loadMoreError = null;
    notifyListeners();
  }

  Future<void> _read({required bool append}) async {
    final labels = _labels;
    if (labels == null ||
        notifierDisposed ||
        !_active ||
        (append && (!_hasMore || loading || _loadingMore || error != null))) {
      return;
    }
    final filter = search.searchFilter;
    final scope = (
      keywords: filter.keywords,
      start: filter.startDate,
      end: filter.endDate,
      cities: _selectedCities,
      labels: filter.keywords.isEmpty ? null : labels,
    );
    const pageSize = ControllerOfflineRecords.pageSize;
    final retain = scope == _publishedScope;
    // Read the loaded window again in one pass so a refresh doesn't shrink
    // the scrollable back to page one.
    final limit = !append && retain && _offset > pageSize ? _offset : pageSize;
    final ticket = ++_generation;
    _started = true;
    if (append) {
      _loadingMore = true;
    } else {
      loading = true;
      _loadingMore = false;
      if (!retain) _clearSnapshot();
    }
    error = _loadMoreError = null;
    notifyListeners();
    final lookup = ModelOfflineMemorySearch(
      keywords: scope.keywords,
      start: scope.start,
      end: scope.end,
      labels: labels,
    );
    bool current() => !notifierDisposed && _active && _generation == ticket;
    if (!current()) return;
    try {
      final page = await records.readMemoryPage(
        lookup,
        offset: append ? _offset : 0,
        city: scope.cities.length == 1 ? scope.cities.first : null,
        cities: scope.cities.length > 1 ? scope.cities : null,
        includeCounts: !append,
        limit: limit + 1,
      );
      if (!current()) return;
      final pageRows = page.rows;
      final visible = pageRows.take(limit);
      final seen = {
        if (append)
          for (final event in events) event.id,
      };
      final nextEvents = List<EventItem>.unmodifiable([
        if (append) ...events,
        for (final row in visible)
          if (seen.add(row['id'] as String)) EventItem.fromJson(json: row),
      ]);
      if (!append) {
        cityCounts = page.cityCounts;
        totalMatches = page.total;
        _publishedScope = scope;
      }
      _offset = (append ? _offset : 0) + visible.length;
      events = nextEvents;
      _hasMore = pageRows.length > limit;
    } catch (failure) {
      if (current()) {
        if (append) {
          _loadMoreError = failure;
        } else {
          error = failure;
        }
      }
    } finally {
      if (current()) {
        loading = false;
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    records.access.removeListener(_accessChanged);
    _generation++;
    _debounce?.cancel();
    textController.dispose();
    super.dispose();
  }
}
