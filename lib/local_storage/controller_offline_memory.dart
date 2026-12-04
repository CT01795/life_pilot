import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef _MemoryScope = ({
  String keywords,
  DateTime? start,
  DateTime? end,
  String? city,
  EventSearchLabels? labels,
});

class ControllerOfflineMemory extends SafeChangeNotifier {
  ControllerOfflineMemory(this.records) {
    records.access.addListener(_accessChanged);
  }
  final ControllerOfflineRecords records;
  final search = ModelEvent();
  final textController = TextEditingController();
  EventSearchLabels? _labels;
  Timer? _debounce;
  int _generation = 0;
  int _offset = 0;
  int _refreshRevision = 0;
  bool _started = false;
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  Object? error;
  Object? loadMoreError;
  _MemoryScope? _publishedScope;
  int get refreshRevision => _refreshRevision;
  List<EventItem> events = const [];
  Map<String, Map<String, dynamic>> rows = const {};
  Map<String, int> cityCounts = const {};
  int totalMatches = 0;
  String? selectedCity;

  bool get hasFilters =>
      search.searchFilter.tags.isNotEmpty ||
      search.searchFilter.startDate != null ||
      search.searchFilter.endDate != null ||
      selectedCity != null;

  void selectCity(String? city) {
    if (selectedCity == city) return;
    selectedCity = city;
    unawaited(reload());
  }

  void show(EventSearchLabels labels, {bool refresh = false}) {
    final changed = _labels != labels;
    _labels = labels;
    if (!_started || refresh || changed && hasFilters) unawaited(reload());
  }

  void toggleSearch() {
    search.setSearchPanelVisible(!search.showSearchPanel);
    notifyListeners();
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
    unawaited(reload());
  }

  void removeTag(String tag) => submitKeywords(
    search.searchFilter.tags.where((word) => word != tag).join(' '),
  );

  void updateStart(DateTime? value) {
    search.updateStartDate(value);
    unawaited(reload());
  }

  void updateEnd(DateTime? value) {
    search.updateEndDate(value);
    unawaited(reload());
  }

  void clear() {
    _debounce?.cancel();
    textController.clear();
    search.clearSearchAll();
    selectedCity = null;
    unawaited(reload());
  }

  Future<void> reload() => _read(append: false);
  Future<void> loadMore() => _read(append: true);

  bool get _active => identical(records.access.active, records.profile);

  void _clearSnapshot() {
    _publishedScope = null;
    _offset = 0;
    events = const [];
    rows = const {};
    cityCounts = const {};
    totalMatches = 0;
    hasMore = false;
  }

  void _accessChanged() {
    if (_active || notifierDisposed) return;
    _generation++;
    _debounce?.cancel();
    _clearSnapshot();
    loading = loadingMore = false;
    error = loadMoreError = null;
    notifyListeners();
  }

  Future<void> _read({required bool append}) async {
    final labels = _labels;
    if (labels == null ||
        notifierDisposed ||
        !_active ||
        (append && (!hasMore || loading || loadingMore || error != null))) {
      return;
    }
    final filter = search.searchFilter;
    final scope = (
      keywords: filter.keywords,
      start: filter.startDate,
      end: filter.endDate,
      city: selectedCity,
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
      loadingMore = true;
    } else {
      loading = true;
      loadingMore = false;
      if (!retain) _clearSnapshot();
    }
    error = loadMoreError = null;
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
        city: scope.city,
        includeCounts: !append,
        limit: limit + 1,
      );
      if (!current()) return;
      var pageRows = page.rows;
      var resolvedCity = scope.city;
      if (!append) {
        if (scope.city != null && !page.cityCounts.containsKey(scope.city)) {
          pageRows = (await records.readMemoryPage(
            lookup,
            offset: 0,
            includeCounts: false,
            limit: limit + 1,
          )).rows;
          if (!current()) return;
          resolvedCity = null;
        }
      }
      final visible = pageRows.take(limit).toList(growable: false);
      final nextRows = Map<String, Map<String, dynamic>>.unmodifiable({
        if (append) ...rows,
        for (final row in visible) row['id'] as String: row,
      });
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
        selectedCity = resolvedCity;
        cityCounts = page.cityCounts;
        totalMatches = page.total;
        _publishedScope = (
          keywords: scope.keywords,
          start: scope.start,
          end: scope.end,
          city: resolvedCity,
          labels: scope.labels,
        );
        if (pageRows.length > limit) _refreshRevision++;
      }
      _offset = (append ? _offset : 0) + visible.length;
      rows = nextRows;
      events = nextEvents;
      hasMore = pageRows.length > limit;
    } catch (failure) {
      if (current()) {
        if (append) {
          loadMoreError = failure;
        } else {
          error = failure;
        }
      }
    } finally {
      if (current()) {
        loading = false;
        loadingMore = false;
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
    search.dispose();
    super.dispose();
  }
}
