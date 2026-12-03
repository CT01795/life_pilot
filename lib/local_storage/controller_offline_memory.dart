import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerOfflineMemory extends SafeChangeNotifier {
  ControllerOfflineMemory(this.records);
  final ControllerOfflineRecords records;
  final search = ModelEvent();
  final textController = TextEditingController();
  EventSearchLabels? _labels;
  Timer? _debounce;
  int _generation = 0;
  int _offset = 0;
  bool _started = false;
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  Object? error;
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

  Future<void> _read({required bool append}) async {
    final labels = _labels;
    if (labels == null ||
        notifierDisposed ||
        (append && (!hasMore || loading || loadingMore))) {
      return;
    }
    final ticket = ++_generation;
    _started = true;
    if (append) {
      loadingMore = true;
    } else {
      loading = true;
      loadingMore = false;
      _offset = 0;
      events = const [];
      rows = const {};
      hasMore = false;
    }
    error = null;
    notifyListeners();
    final filter = search.searchFilter;
    final lookup = ModelOfflineMemorySearch(
      keywords: filter.keywords,
      start: filter.startDate,
      end: filter.endDate,
      labels: labels,
    );
    bool current() => !notifierDisposed && _generation == ticket;
    try {
      final page = await records.readMemoryPage(
        lookup,
        offset: _offset,
        city: selectedCity,
        includeCounts: !append,
      );
      if (!current()) return;
      var pageRows = page.rows;
      if (!append) {
        if (selectedCity != null &&
            !page.cityCounts.containsKey(selectedCity)) {
          pageRows = (await records.readMemoryPage(
            lookup,
            offset: 0,
            includeCounts: false,
          )).rows;
          if (!current()) return;
          selectedCity = null;
        }
        cityCounts = page.cityCounts;
        totalMatches = page.total;
      }
      final visible = pageRows.take(ControllerOfflineRecords.pageSize);
      _offset += visible.length;
      rows = Map.unmodifiable({
        ...rows,
        for (final row in visible) row['id'] as String: row,
      });
      final seen = {for (final event in events) event.id};
      events = List.unmodifiable([
        ...events,
        for (final row in visible)
          if (seen.add(row['id'] as String)) EventItem.fromJson(json: row),
      ]);
      hasMore = pageRows.length > ControllerOfflineRecords.pageSize;
    } catch (failure) {
      if (current()) error = failure;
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
    _generation++;
    _debounce?.cancel();
    textController.dispose();
    search.dispose();
    super.dispose();
  }
}
