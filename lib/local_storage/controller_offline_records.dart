import 'package:flutter/foundation.dart' show Uint8List;
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/accounting/controller_ledger_overview_opening.dart';
import 'package:life_pilot/accounting/controller_ledger_account_images.dart';
import 'package:life_pilot/accounting/repository_local_ledger_image.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/calendar/model_calendar_recurrence.dart';
import 'package:life_pilot/calendar/repository_local_calendar_reminders.dart';
import 'package:life_pilot/accounting/model_ledger_account_option.dart';
import 'package:life_pilot/accounting/repository_ledger_account_options.dart';
import 'package:life_pilot/event/event_date_range.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/service_event_transfer.dart';
import 'package:life_pilot/event/service_memory_thumbnail.dart';
import 'dart:async';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_ledger_entry.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/local_storage/repository_local_record_history.dart';
import 'package:life_pilot/local_storage/repository_local_event_account.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_schedule_query.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:uuid/uuid.dart';

typedef OfflineLedgerPageRow = ({
  Map<String, dynamic> source,
  LedgerRecordTileData? display,
});

/// An editor is permanently bound to its original unlocked user and cannot
/// begin or finish a transaction on behalf of the next unlocked user.
final class ControllerOfflineRecords {
  ControllerOfflineRecords(this.access, this.profile, {LocalDataStore? store})
    : _store = store ?? access.profiles.store {
    access.addListener(_clearDraftsWhenLocked);
  }

  final ControllerOfflineAccess access;
  final OfflineProfile profile;
  final LocalDataStore _store;
  final overviewOpening = ControllerLedgerOverviewOpening();
  final _imageRevisions = <(OfflineRecordKind, String), int>{};

  int imageRevision(OfflineRecordKind kind, String id) =>
      _imageRevisions[(kind, id)] ?? 0;
  final _ledgerStatisticsRevisions = <(OfflineRecordKind, String), int>{};
  final _ledgerModuleRevisions = <OfflineRecordKind, int>{};
  final _draftTargets = <OfflineRecordKind, (String?, Object)>{};
  final _draftDefaults = <OfflineRecordKind, (int, Map<String, dynamic>?)>{};

  void _clearDraftsWhenLocked() {
    if (!identical(access.active, profile)) {
      _store.clearLedgerAccountOptionReads(profile.account);
      _imageRevisions.clear();
      _draftTargets.clear();
      _draftDefaults.clear();
    }
  }

  void dispose() {
    access.removeListener(_clearDraftsWhenLocked);
    _store.clearLedgerAccountOptionReads(profile.account);
    _imageRevisions.clear();
    _draftTargets.clear();
    _draftDefaults.clear();
  }

  void selectLedgerDraftAccount(OfflineRecordKind kind, String? accountId) {
    if (_draftTargets[kind]?.$1 == accountId) return;
    _draftTargets[kind] = (accountId, Object());
    _draftDefaults.remove(kind);
  }

  int ledgerStatisticsRevision(OfflineRecordKind kind, String id) =>
      (_ledgerStatisticsRevisions[(kind, id)] ?? 0) +
      (_ledgerModuleRevisions[kind] ?? 0);

  void invalidateLedgerModuleStatistics(OfflineRecordKind kind) {
    _draftDefaults.remove(kind);
    _ledgerModuleRevisions.update(
      kind,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
  }

  void invalidateLedgerStatistics(OfflineRecordKind kind, String id) {
    if (_draftTargets[kind]?.$1 == id) _draftDefaults.remove(kind);
    _ledgerStatisticsRevisions.update(
      (kind, id),
      (v) => v + 1,
      ifAbsent: () => 1,
    );
  }

  static const pageSize = 40;

  void _ensureCurrent() => access.assertActive(profile);
  static bool _usableLedger(Map? row) =>
      ModelLedgerAccountCategory.isActive(row);

  Future<OfflineLinkedLedgerAccount?> linkedLedger(
    OfflineRecordKind kind,
    String eventId,
  ) async {
    if (!kind.isLedger || eventId.isEmpty) {
      throw ArgumentError('Invalid ledger link');
    }
    await access.confirmActive(profile);
    final account = await RepositoryLocalEventAccount(store: _store)
        .findOffline(
          profile: profile,
          eventId: eventId,
          accountResource: kind.resource,
          detailResource: kind.child!.resource,
        );
    await access.confirmActive(profile);
    return account == null ? null : OfflineLinkedLedgerAccount.fromRow(account);
  }

  static String _homeAccountKey(OfflineRecordKind kind) => switch (kind) {
    OfflineRecordKind.accounting => 'accounting_account',
    OfflineRecordKind.points => 'point_account',
    _ => throw ArgumentError.value(kind),
  };

  Future<OfflineHomeLedgerTarget?> selectHomeLedger(
    OfflineRecordKind kind,
    String? id,
  ) async {
    await access.confirmActive(profile);
    final key = _homeAccountKey(kind);
    final resource = TableNames.dashboardSetting;
    final owner = profile.account;
    OfflineHomeLedgerTarget? selected;
    await _store.writeOfflineAtomically(
      profile: profile,
      assertActive: _ensureCurrent,
      operation: (read, write) async {
        final row = id == null ? null : await read(kind.resource, id);
        if (id != null && !_usableLedger(row)) {
          throw StateError('offline_entry_account_required');
        }
        if (id != null) {
          selected = (
            id: id,
            name: parseOptionalStringValue(row?['account']),
            currency: kind.needsCurrency
                ? parseOptionalStringValue(row?['main_currency']) ??
                      currencyList.first
                : '',
          );
        }
        final current = await read(resource, owner);
        await write(resource, owner, {
          ...?current,
          Fields.account: owner,
          '${key}_id': id,
          '${key}_name': row?['account'],
        }, exists: current != null);
      },
    );
    if (identical(access.active, profile)) selectLedgerDraftAccount(kind, id);
    return selected;
  }

  Future<List<Map<String, dynamic>>> readHomeLedgerPreview(
    OfflineRecordKind kind,
    String id,
    DateTime day, {
    String? currency,
  }) async {
    profile.requireResource(kind.resource);
    await access.confirmActive(profile);
    final result = await _store.ledgerDaySummary(
      owner: profile.account,
      resource: kind.child!.resource,
      accountId: id,
      day: day,
      currency: currency,
    );
    await access.confirmActive(profile);
    return result.rows;
  }

  Future<Map<String, dynamic>?> _readHomeSettings() => _store.readOnlyRow(
    owner: profile.account,
    resource: TableNames.dashboardSetting,
    id: profile.account,
  );

  /// The home card can display a recovered default, but quick entry should
  /// not write to that account unless the user actually selected it.
  Future<String?> explicitHomeLedgerId(OfflineRecordKind kind) async {
    if (!kind.isLedger) throw ArgumentError('Not a ledger account');
    profile.requireResource(kind.resource);
    await access.confirmActive(profile);
    final settings = await _readHomeSettings();
    await access.confirmActive(profile);
    return parseOptionalStringValue(settings?['${_homeAccountKey(kind)}_id']);
  }

  Future<({Map<String, dynamic>? account, String currency, num total})>
  readHomeLedger(OfflineRecordKind kind, DateTime now) async {
    profile.requireResource(kind.resource);
    await access.confirmActive(profile);
    final settings = await _readHomeSettings();
    final key = '${_homeAccountKey(kind)}_id';
    final id = parseStringValue(settings?[key]);
    Map<String, dynamic>? account;
    if (id.isNotEmpty) account = await _row(kind, id);
    if (!_usableLedger(account) &&
        (id.isNotEmpty || settings?.containsKey(key) != true)) {
      account = await _store.defaultAccount(
        owner: profile.account,
        resource: kind.resource,
      );
    }
    if (!_usableLedger(account)) account = null;
    final currency = kind.needsCurrency
        ? parseOptionalStringValue(account?['main_currency']) ??
              currencyList.first
        : '';
    final accountId = parseStringValue(account?['id']);
    final day = accountId.isEmpty
        ? null
        : await _store.ledgerDaySummary(
            owner: profile.account,
            resource: kind.child!.resource,
            accountId: accountId,
            day: now,
            currency: kind.needsCurrency ? currency : null,
            previewLimit: 0,
          );
    await access.confirmActive(profile);
    profile.requireResource(kind.resource);
    return (account: account, currency: currency, total: day?.total ?? 0);
  }

  Future<List<CalendarEvent>> readHomeSchedule(DateTime now) async {
    await access.confirmActive(profile);
    final owner = profile.account;
    final schedule = ModelDashboardScheduleQuery(now);
    final calendar = await _store.calendarRowsInRange(
      owner: owner,
      resource: TableNames.calendarEvents,
      start: schedule.reviewStart,
      end: schedule.rangeEnd,
    );
    await access.confirmActive(profile);
    return schedule.selectLocal(
      calendar.where((row) {
        final eventOwner = parseStringValue(
          row[Fields.account],
        ).trim().toLowerCase();
        return eventOwner.isEmpty || eventOwner == owner;
      }),
    );
  }

  Future<ModelLedgerAccountOptionPage> readHomeAccountOptions(
    OfflineRecordKind kind, {
    required String search,
    required Map<String, dynamic>? cursor,
    required String? selectedId,
  }) async {
    if (!kind.isLedger) throw ArgumentError.value(kind);
    profile.requireResource(kind.resource);
    await access.confirmActive(profile);
    final page = await RepositoryLedgerAccountOptions.readLocalPage(
      store: _store,
      owner: profile.account,
      resource: kind.resource,
      search: search,
      cursor: cursor,
      selectedId: selectedId,
      limit: pageSize,
    );
    await access.confirmActive(profile);
    return page;
  }

  Future<List<OfflineLinkedLedgerAccount>> readLinkableLedgerAccounts(
    OfflineRecordKind kind, {
    required AccountCategory category,
    required String search,
    required int offset,
    required int limit,
  }) async {
    if (!kind.isLedger) throw ArgumentError.value(kind);
    final rows = await _readLedgerRows(
      kind,
      accountCategory: category,
      ledgerSearch: search,
      offset: offset,
      limit: limit,
    );
    return List.unmodifiable(rows.map(OfflineLinkedLedgerAccount.fromRow));
  }

  Future<List<Map<String, dynamic>>> _readLedgerRows(
    OfflineRecordKind kind, {
    String? parentId,
    int offset = 0,
    AccountCategory? accountCategory,
    String ledgerSearch = '',
    bool? positiveEntry,
    String? primaryCategory,
    Set<String> categorySearchKeys = const {},
    bool Function(Object?)? matchesDate,
    int limit = pageSize + 1,
    void Function(Map row)? onMatch,
  }) async {
    await access.confirmActive(profile);
    if (!kind.isLedger && !kind.isEntry) {
      throw ArgumentError('offline_ledger_resource_required');
    }
    if (kind.isEntry && (parentId == null || parentId.isEmpty)) {
      throw ArgumentError('offline_entry_account_required');
    }
    final keyword = ledgerSearch.trim().toLowerCase();
    bool matchesLedger(Map row) {
      final fields = kind.isLedger
          ? const ['account']
          : const ['description', 'primary_category', 'group'];
      return fields.any(
            (field) =>
                parseStringValue(row[field]).toLowerCase().contains(keyword),
          ) ||
          (kind.isEntry &&
              categorySearchKeys.contains(
                parseStringValue(
                  row['primary_category'],
                  fallback: RecordCategories.uncategorized,
                ),
              ));
    }

    final result = await _store.readOfflineMatchingPage(
      profile: profile,
      resource: kind.resource,
      matches: (row) =>
          (!kind.isLedger || _usableLedger(row)) &&
          (accountCategory == null ||
              ModelLedgerAccountCategory.normalize(row['category']) ==
                  accountCategory) &&
          (!kind.isEntry || row['account_id'] == parentId) &&
          (matchesDate?.call(row['date']) ?? true) &&
          (!kind.isEntry ||
              primaryCategory == null ||
              parseStringValue(
                    row['primary_category'],
                    fallback: RecordCategories.uncategorized,
                  ) ==
                  primaryCategory) &&
          (keyword.isEmpty || matchesLedger(row)) &&
          (!kind.isEntry ||
              positiveEntry == null ||
              (positiveEntry
                  ? parseNumValue(row['value']) > 0
                  : parseNumValue(row['value']) < 0)),
      offset: offset,
      limit: limit,
      onMatch: onMatch,
    );
    await access.confirmActive(profile);
    return result;
  }

  Future<OfflineMemoryPage> readMemoryPage(
    ModelOfflineMemorySearch search, {
    required int offset,
    required bool includeCounts,
    String? city,
    Set<String>? cities,
    int limit = pageSize + 1,
  }) async {
    await access.confirmActive(profile);
    final page = await _store.readOfflineMemoryPage(
      profile: profile,
      search: search,
      offset: offset,
      limit: limit,
      city: city,
      cities: cities,
      includeCounts: includeCounts,
    );
    await access.confirmActive(profile);
    return page;
  }

  Future<({List<Map<String, dynamic>> rows, num positive, num negative})>
  _readLedgerFirstPage(
    OfflineRecordKind kind, {
    required String parentId,
    required String ledgerSearch,
    required bool? positiveEntry,
    required String? primaryCategory,
    required Set<String> categorySearchKeys,
    bool Function(Object?)? matchesDate,
    String? currency,
  }) async {
    num positive = 0, negative = 0;
    final rows = await _readLedgerRows(
      kind,
      parentId: parentId,
      ledgerSearch: ledgerSearch,
      positiveEntry: positiveEntry,
      primaryCategory: primaryCategory,
      categorySearchKeys: categorySearchKeys,
      matchesDate: matchesDate,
      onMatch: (row) {
        if (currency != null && row['currency'] != currency) return;
        final value = parseNumValue(row['value']);
        if (value > 0) positive += value;
        if (value < 0) negative += value;
      },
    );
    return (rows: rows, positive: positive, negative: negative);
  }

  Future<LedgerExplorerPage<Map<String, dynamic>>> _readLedgerPage(
    OfflineRecordKind kind, {
    required LedgerExplorerFilter filter,
    required int offset,
    String? parentId,
    AccountCategory? accountCategory,
  }) async {
    LedgerExplorerTotals? totals;
    final List<Map<String, dynamic>> rows;
    if (kind.isEntry && parentId != null && offset == 0) {
      final first = await _readLedgerFirstPage(
        kind,
        parentId: parentId,
        ledgerSearch: filter.keyword,
        positiveEntry: filter.positive,
        primaryCategory: filter.category,
        categorySearchKeys: filter.categoryKeys,
        matchesDate: filter.hasDates ? filter.prepareDateMatcher() : null,
        currency: filter.currency,
      );
      rows = first.rows;
      totals = (positive: first.positive, negative: first.negative);
    } else {
      rows = await _readLedgerRows(
        kind,
        offset: offset,
        parentId: parentId,
        accountCategory: accountCategory,
        ledgerSearch: filter.keyword,
        positiveEntry: filter.positive,
        primaryCategory: filter.category,
        categorySearchKeys: filter.categoryKeys,
        matchesDate: filter.hasDates ? filter.prepareDateMatcher() : null,
      );
    }
    return LedgerExplorerPage(
      rows: List.unmodifiable(rows.take(pageSize)),
      nextOffset: rows.length > pageSize ? offset + pageSize : null,
      totals: totals,
    );
  }

  Future<LedgerExplorerPage<OfflineLedgerPageRow>> readWorkspaceLedgerPage(
    OfflineRecordKind kind, {
    required LedgerExplorerFilter filter,
    required int offset,
    String? parentId,
    AccountCategory? accountCategory,
  }) async {
    final page = await _readLedgerPage(
      kind,
      filter: filter,
      offset: offset,
      parentId: parentId,
      accountCategory: accountCategory,
    );
    return page.map(
      (row) =>
          (source: row, display: kind.isEntry ? _entryTile(kind, row) : null),
    );
  }

  LedgerRecordTileData _entryTile(OfflineRecordKind kind, Map row) =>
      LedgerRecordTileData(
        id: row['id'] as String,
        description: parseStringValue(row['description']),
        date: tryParseDateTimeValue(row['date'], toLocal: true),
        primaryCategory: parseStringValue(
          row['primary_category'],
          fallback: RecordCategories.uncategorized,
        ),
        secondaryCategory: parseOptionalStringValue(row['group']),
        value: tryParseNumValue(row['value']),
        points: kind == OfflineRecordKind.pointsEntry,
        currency: parseOptionalStringValue(row['currency']),
      );

  Future<EditorSaveResult> saveWorkspaceLedgerEntry(
    OfflineRecordKind kind, {
    required String? id,
    required String accountId,
    required Map<String, Object?> fields,
    required bool Function() isCurrent,
    required LedgerExplorerFilter Function() filter,
    required ControllerLedgerPagination<OfflineLedgerPageRow> pages,
  }) async {
    if (!kind.isEntry) throw ArgumentError.value(kind);
    void assertCurrent() {
      if (!isCurrent()) throw StateError('Account scope changed');
    }

    assertCurrent();
    final row = await _save(
      kind,
      fields,
      id: id,
      parentId: accountId,
      assertTargetCurrent: assertCurrent,
    );
    if (!isCurrent()) return const EditorSaveResult();
    final savedFilter = filter();
    final viewport = pages.viewportRevision;
    final matches = savedFilter.prepareMatcher()(row);
    final updated = (
      source: Map<String, dynamic>.from(row),
      display: _entryTile(kind, row),
    );
    LedgerExplorerOrder order(OfflineLedgerPageRow row) => (
      id: parseStringValue(row.source['id']),
      category: parseStringValue(row.source['primary_category']),
      date: tryParseDateTimeValue(row.source['date']),
    );
    var first = true;
    bool sameViewport() =>
        isCurrent() &&
        identical(pages.viewportRevision, viewport) &&
        savedFilter.sameQueryAs(filter());
    return EditorSaveResult(
      isCurrent: sameViewport,
      outsideFilter: !matches,
      issues: () async {
        final issue = await editorSaveReadIssue(
          isCurrent: sameViewport,
          read: () async {
            if (!first) {
              await pages.retry();
              return pages.error == null;
            }
            first = false;
            return pages.refreshAfterWrite(
              (visible) => id == null || visible.source['id'] != id
                  ? visible
                  : matches
                  ? updated
                  : null,
              order: id == null
                  ? null
                  : (a, b) => compareLedgerExplorerOrder(order(a), order(b)),
            );
          },
        );
        return [?issue];
      }(),
    );
  }

  Future<OfflineLinkedLedgerAccount> createLinkedLedger(
    OfflineRecordKind kind,
    AccountCategory category,
    String name, {
    required String eventId,
    String? currency,
  }) async {
    if (!kind.isLedger || eventId.trim().isEmpty) {
      throw ArgumentError('Invalid ledger link');
    }
    final created = await _save(kind, {
      'account': name,
      'category': category.name,
      if (kind.needsCurrency) 'main_currency': currency ?? currencyList.first,
    }, newId: eventId);
    _ensureCurrent();
    return OfflineLinkedLedgerAccount.fromRow(created);
  }

  String? newLedgerCurrency(OfflineRecordKind kind) =>
      kind.needsCurrency ? currencyList.first : null;

  Future<void> createLedgerAccount(
    OfflineRecordKind kind, {
    required String name,
    required AccountCategory category,
    String? currency,
  }) async {
    if (!kind.isLedger) throw ArgumentError.value(kind);
    await _save(kind, {
      'account': name,
      'category': category.name,
      if (kind.needsCurrency)
        'main_currency': currency ?? newLedgerCurrency(kind),
    });
  }

  Future<void> editLedgerIdentity(
    OfflineRecordKind kind,
    String id, {
    required String name,
    required AccountCategory category,
  }) async {
    if (!kind.isLedger) throw ArgumentError.value(kind);
    await access.confirmActive(profile);
    await _store.updateLedgerAccountIdentity(
      owner: profile.account,
      resource: kind.resource,
      id: id,
      name: name,
      category: category,
      assertCurrent: _ensureCurrent,
      offlineProfile: profile,
    );
  }

  Future<EditorSaveResult> saveLedgerOverviewAccount(
    OfflineRecordKind kind, {
    String? id,
    required String name,
    required AccountCategory category,
    String? currency,
    required AccountCategory Function() visibleCategory,
    required String Function() keyword,
    required bool Function() isCurrent,
    required ControllerLedgerPagination<OfflineLedgerPageRow> pages,
  }) async {
    if (!isCurrent()) throw StateError('Account scope changed');
    if (id == null) {
      await createLedgerAccount(
        kind,
        name: name,
        category: category,
        currency: currency,
      );
    } else {
      await editLedgerIdentity(kind, id, name: name, category: category);
    }
    if (!isCurrent()) return const EditorSaveResult();
    final viewport = pages.viewportRevision;
    final selected = visibleCategory();
    final search = keyword();
    final matches = ModelLedgerAccountCategory.matchesIdentityFilter(
      name: name,
      category: category,
      visibleCategory: selected,
      search: search,
    );
    bool sameViewport() =>
        isCurrent() &&
        identical(viewport, pages.viewportRevision) &&
        selected == visibleCategory() &&
        search == keyword();
    var first = true;
    return EditorSaveResult(
      outsideFilter: !matches,
      issues: () async {
        final issue = await editorSaveReadIssue(
          isCurrent: sameViewport,
          read: () async {
            if (!first) {
              await pages.retry();
              return pages.error == null;
            }
            first = false;
            return id == null
                ? pages.refreshAfterWrite((row) => row)
                : _refreshAfterLedgerIdentityChange(
                    id,
                    name: name,
                    category: category,
                    matches: matches,
                    pages: pages,
                  );
          },
        );
        return [?issue];
      }(),
    );
  }

  /// Publish the committed identity without clearing the active viewport.
  Future<bool> _refreshAfterLedgerIdentityChange(
    String id, {
    required String name,
    required AccountCategory category,
    required bool matches,
    required ControllerLedgerPagination<OfflineLedgerPageRow> pages,
  }) {
    final savedName = name.trim();
    return pages.refreshAfterWrite((row) {
      if (row.source['id'] != id) return row;
      if (!matches) return null;
      return (
        source: {
          ...row.source,
          'account': savedName,
          'category': category.name,
        },
        display: row.display,
      );
    });
  }

  Future<void> refreshAfterLedgerDeletion(
    String id,
    ControllerLedgerPagination<OfflineLedgerPageRow> pages,
  ) async {
    await pages.refreshAfterWrite((row) => row.source['id'] == id ? null : row);
  }

  /// A retry reads the persisted currency; it never resends the write or
  /// publishes a stale choice captured before a more recent change.
  Future<void> refreshAfterAccountingCurrencyChange(
    String id, {
    required ControllerLedgerPagination<OfflineLedgerPageRow> pages,
    required bool Function() isCurrent,
    required Future<void> Function(String) refreshSummary,
  }) async {
    if (!isCurrent()) return;
    final row = await readDetail(OfflineRecordKind.accounting, id);
    if (!isCurrent()) return;
    final currency = parseOptionalStringValue(row['main_currency']);
    await pages.reconcileVisibleRows(
      (row) => row.source['id'] == id
          ? (
              source: {...row.source, 'main_currency': currency},
              display: row.display,
            )
          : row,
    );
    if (isCurrent()) await refreshSummary(id);
  }

  Future<bool> switchAccountingCurrency(String id, String currency) async {
    await access.confirmActive(profile);
    final changed = await _store.switchAccountingCurrency(
      owner: profile.account,
      id: id,
      currency: currency,
      assertCurrent: _ensureCurrent,
      offlineProfile: profile,
    );
    if (changed) invalidateLedgerStatistics(OfflineRecordKind.accounting, id);
    return changed;
  }

  Future<void> save(
    OfflineRecordKind kind,
    Map<String, Object?> fields, {
    String? id,
    String? parentId,
  }) async {
    await _save(kind, fields, id: id, parentId: parentId);
  }

  Future<Map<String, Object?>> _save(
    OfflineRecordKind kind,
    Map<String, Object?> fields, {
    String? id,
    String? parentId,
    String? newId,
    void Function()? assertTargetCurrent,
  }) async {
    _ensureCurrent();
    final previous = id == null ? null : await _row(kind, id);
    if (id != null && previous == null) {
      throw StateError('offline_record_missing');
    }
    if (kind.isEntry) {
      if (parentId == null ||
          !_usableLedger(await _row(kind.parent!, parentId)) ||
          (previous != null && previous['account_id'] != parentId)) {
        throw StateError('offline_entry_account_required');
      }
    }
    await access.confirmActive(profile);
    final recordId = id ?? newId ?? const Uuid().v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      if (kind.isEvent) ...{'account': profile.account, 'is_completed': false},
      if (kind.isLedger) ...{
        'created_by': profile.account,
        'category': AccountCategory.personal.name,
        'is_valid': true,
        kind == OfflineRecordKind.accounting ? 'balance' : 'points': 0,
      },
      if (kind.isEntry) ...{
        'account_id': parentId,
        'type': kind == OfflineRecordKind.accountingEntry
            ? 'balance'
            : 'points',
        'primary_category': RecordCategories.uncategorized,
        'group': '',
      },
      'created_at': now,
      ...?previous,
      for (final entry in fields.entries)
        if (_fields(kind).contains(entry.key)) entry.key: entry.value,
      if (kind.isLedger)
        'category': ModelLedgerAccountCategory.normalize(
          fields.containsKey('category')
              ? fields['category']
              : previous?['category'],
        ).name,
      'id': recordId,
    };
    await _store.putOffline(
      profile: profile,
      resource: kind.resource,
      id: recordId,
      data: values,
      syncState: previous == null
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: () {
        _ensureCurrent();
        assertTargetCurrent?.call();
      },
      expectedExisting: id != null,
    );
    if (kind.isEntry) invalidateLedgerStatistics(kind.parent!, parentId!);
    return values;
  }

  Future<Map<String, dynamic>?> ledgerEntryDraft(
    OfflineRecordKind kind, {
    required String accountId,
    String? id,
    Map<String, dynamic>? visibleRow,
  }) async {
    final parent = kind.parent;
    if (parent == null) throw ArgumentError('offline_entry_account_required');
    profile.requireResource(kind.resource);
    _ensureCurrent();
    selectLedgerDraftAccount(parent, accountId);
    final target = _draftTargets[parent]!;
    if (id != null &&
        visibleRow != null &&
        visibleRow['id'] == id &&
        visibleRow['account_id'] == accountId &&
        ModelOfflineLedgerEntry.canEditFromPreview(
          visibleRow,
          needsCurrency: kind.needsCurrency,
        )) {
      profile.requireResource(parent.resource);
      return visibleRow;
    }
    await access.confirmActive(profile);
    if (!_usableLedger(await _row(parent, accountId))) {
      throw StateError('offline_entry_account_required');
    }
    _ensureCurrent();
    if (id != null) {
      final row = await readDetail(kind, id, parentId: accountId);
      if (!ModelOfflineLedgerEntry.hasEditAmountAndDate(
        row,
        needsCurrency: kind.needsCurrency,
      )) {
        throw const FormatException('Invalid ledger entry date or amount');
      }
      return row;
    }
    int revision() =>
        _store.ledgerDetailRevision(profile.account, kind.resource);
    final history = RepositoryLocalRecordHistory(store: _store);
    while (true) {
      final version = revision();
      final cached = _draftDefaults[parent];
      if (cached != null &&
          cached.$1 == version &&
          _draftTargets[parent] == target) {
        return cached.$2;
      }
      Map<String, dynamic>? row;
      try {
        row = await history.latestEntryDefaults(
          owner: profile.account,
          resource: kind.resource,
          accountId: accountId,
          type: kind == OfflineRecordKind.accountingEntry
              ? 'balance'
              : 'points',
        );
      } catch (_) {
        await access.confirmActive(profile);
        throw const ManualEntryDefaultsUnavailable();
      }
      await access.confirmActive(profile);
      if (version != revision()) continue;
      // Only keep prefill fields. Never reuse a previous date or description.
      final defaults = row == null
          ? null
          : Map<String, dynamic>.unmodifiable({
              for (final key in [
                'value',
                'currency',
                'primary_category',
                'group',
              ])
                if (row.containsKey(key)) key: row[key],
            });
      if (_draftTargets[parent] == target) {
        _draftDefaults[parent] = (version, defaults);
      }
      return defaults;
    }
  }

  Future<({(bool, String)? accounting, (bool, String)? points})>
  completionLedgerDefaults({String? accountingId, String? pointsId}) async {
    final (accounting, points) = await (
      accountingId == null
          ? Future<Map<String, dynamic>?>.value()
          : ledgerEntryDraft(
              OfflineRecordKind.accountingEntry,
              accountId: accountingId,
            ),
      pointsId == null ||
              !profile.allowsResource(OfflineRecordKind.pointsEntry.resource)
          ? Future<Map<String, dynamic>?>.value()
          : ledgerEntryDraft(
              OfflineRecordKind.pointsEntry,
              accountId: pointsId,
            ),
    ).wait;
    return (
      accounting: ModelRecordEntryDefaults.accountingDirectionAndCategory(
        accounting,
      ),
      points: ModelRecordEntryDefaults.pointDirectionAndCategory(points),
    );
  }

  List<EventCopyDestination> get copyDestinations =>
      localEventCopyDestinations(profile.allowsResource);

  LedgerAccountImages accountImages(OfflineRecordKind kind, String id) => (
    thumbnail: () => _readLedgerImage(kind, id, thumbnail: true),
    original: () => _readLedgerImage(kind, id, thumbnail: false),
    save: (picked, current) async {
      final bytes = await picked.readAsBytes();
      if (current()) {
        await _saveLedgerImage(kind, id, bytes, isTargetCurrent: current);
      }
    },
  );

  Future<Uint8List?> _readLedgerImage(
    OfflineRecordKind kind,
    String id, {
    required bool thumbnail,
  }) async {
    profile.requireResource(kind.resource);
    if (!kind.isLedger) throw ArgumentError('offline_entry_account_required');
    await access.confirmActive(profile);
    final bytes = await RepositoryLocalLedgerImage(_store).read(
      owner: profile.account,
      profile: profile,
      resource: kind.resource,
      id: id,
      thumbnail: thumbnail,
      assertCurrent: _ensureCurrent,
    );
    await access.confirmActive(profile);
    return bytes;
  }

  Future<void> _saveLedgerImage(
    OfflineRecordKind kind,
    String id,
    Uint8List bytes, {
    bool Function()? isTargetCurrent,
  }) async {
    if (!kind.isLedger) throw ArgumentError('offline_entry_account_required');
    await access.confirmActive(profile);
    final fields = await RepositoryAccountImage.imageFields(bytes);
    final previous = await _row(kind, id);
    if (isTargetCurrent?.call() == false) return;
    if (!_usableLedger(previous)) {
      throw StateError('offline_entry_account_required');
    }
    try {
      await _save(
        kind,
        fields,
        id: id,
        assertTargetCurrent: () {
          if (isTargetCurrent?.call() == false) {
            throw StateError('Image target is no longer current');
          }
        },
      );
    } catch (_) {
      if (isTargetCurrent?.call() == false) return;
      rethrow;
    }
    if (identical(access.active, profile)) {
      _imageRevisions.update(
        (kind, id),
        (revision) => revision + 1,
        ifAbsent: () => 1,
      );
    }
  }

  Future<Map<String, dynamic>> readDetail(
    OfflineRecordKind kind,
    String id, {
    String? parentId,
  }) async {
    await access.confirmActive(profile);
    final detail = await _row(kind, id);
    await access.confirmActive(profile);
    if (detail == null ||
        (kind.isEntry &&
            (parentId == null || detail['account_id'] != parentId))) {
      throw StateError('offline_record_missing');
    }
    final image = detail['master_graph_url'];
    if (kind == OfflineRecordKind.memories &&
        detail[ServiceMemoryThumbnail.field] == null &&
        image is String) {
      unawaited(_backfillMemoryThumbnail(id, image));
    }
    return detail;
  }

  Future<Map<String, dynamic>?> readHomeLedgerAccount(
    OfflineRecordKind kind,
    String id,
  ) async {
    if (!kind.isLedger) throw ArgumentError.value(kind, 'kind');
    await access.confirmActive(profile);
    final row = await _row(kind, id);
    await access.confirmActive(profile);
    if (row == null || !_usableLedger(row)) return null;
    return {
      'id': row['id'],
      'account': row['account'],
      'main_currency': row['main_currency'],
    };
  }

  Future<EventItem> readEventDetail(OfflineRecordKind kind, String id) async {
    if (!kind.isEvent) throw ArgumentError.value(kind, 'kind');
    return EventItem.fromJson(json: await readDetail(kind, id));
  }

  Future<void> _backfillMemoryThumbnail(String id, String image) async {
    try {
      final thumbnail = await ServiceMemoryThumbnail.encode(image);
      if (thumbnail == null) return;
      await _store.backfillMemoryThumbnail(
        owner: profile.account,
        id: id,
        expectedImage: image,
        thumbnail: thumbnail,
        profile: profile,
        assertCurrent: _ensureCurrent,
      );
    } catch (_) {
      // Locking the device or failing to derive a thumbnail cannot affect reads.
    }
  }

  Future<List<EventItem>> readCalendarWindow(
    DateTime start,
    DateTime end,
  ) async {
    await access.confirmActive(profile);
    final rows = await _store.calendarRowsInRange(
      owner: profile.account,
      resource: TableNames.calendarEvents,
      start: start,
      end: DateTime(end.year, end.month, end.day + 1),
      includeCompleted: true,
    );
    await access.confirmActive(profile);
    return [
      for (final row in rows) EventItem.fromJson(json: row),
    ].where((event) => event.startDate != null).toList(growable: false);
  }

  Future<void> saveCalendarReminders(
    String id,
    CalendarReminderSettings settings,
  ) async {
    await access.confirmActive(profile);
    await _store.updateCalendarReminders(
      owner: profile.account,
      id: id,
      settings: settings,
      assertCurrent: _ensureCurrent,
      offlineProfile: profile,
    );
  }

  Future<({EventItem? previous, EventItem saved})> saveCalendarEvent(
    EventItem event, {
    required bool isNew,
  }) async {
    await access.confirmActive(profile);
    final previous = await _row(OfflineRecordKind.calendar, event.id);
    if ((isNew && previous != null) ||
        (!isNew && previous == null) ||
        event.startDate == null ||
        event.name.trim().isEmpty) {
      throw StateError('offline_calendar_event_invalid');
    }
    final previousEvent = previous == null
        ? null
        : EventItem.fromJson(json: previous);
    final serialized = event.toJson();
    final data = <String, dynamic>{
      if (isNew) ...serialized,
      ...?previous,
      if (!isNew)
        for (final field in const [
          EventFields.name,
          EventFields.country,
          EventFields.city,
          EventFields.location,
          EventFields.type,
          EventFields.description,
          EventFields.masterUrl,
          EventFields.startDate,
          EventFields.endDate,
          EventFields.startTime,
          EventFields.endTime,
          EventFields.subEvents,
          EventFields.mapLat,
          EventFields.mapLng,
          EventFields.reminderOptions,
          EventFields.repeatOptions,
        ])
          field: serialized[field],
      Fields.id: event.id,
      Fields.account: profile.account,
      Fields.createdAt:
          previous?[Fields.createdAt] ??
          DateTime.now().toUtc().toIso8601String(),
    };
    final saved = EventItem.fromJson(json: data);
    await _store.putOffline(
      profile: profile,
      resource: TableNames.calendarEvents,
      id: event.id,
      data: data,
      syncState: isNew
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: _ensureCurrent,
      expectedExisting: !isNew,
    );
    return (previous: previousEvent, saved: saved);
  }

  Future<Set<String>> calendarMemoryIds(Set<String> ids) async {
    await access.confirmActive(profile);
    final resource = OfflineRecordKind.memories.resource;
    profile.requireResource(resource);
    final found = await _store.existingRecordIds(
      owner: profile.account,
      resource: resource,
      ids: ids,
    );
    await access.confirmActive(profile);
    return found;
  }

  Future<Set<String>> completedCalendarIds(Set<String> pending) async {
    await access.confirmActive(profile);
    final resource = OfflineRecordKind.calendar.resource;
    profile.requireResource(resource);
    final found = await RepositoryLocalCalendarReminders(
      _store,
    ).completedIds(owner: profile.account, pending: pending);
    await access.confirmActive(profile);
    return found;
  }

  (DateTime, int)? _repeatChecked;
  Future<List<({EventItem source, EventItem next})>>? _repeatCheckInFlight;
  (DateTime, int)? _repeatChecking;

  Future<List<({EventItem source, EventItem next})>> generateDueCalendarRepeats(
    DateTime date,
  ) async {
    await access.confirmActive(profile);
    final today = DateTime(date.year, date.month, date.day);
    final key = (today, _store.calendarRevision(profile.account));
    if (_repeatChecked == key) return [];
    final existing = _repeatChecking == key ? _repeatCheckInFlight : null;
    if (existing != null) {
      await existing;
      return []; // only the caller that created the events schedules them
    }
    final operation = _generateDueCalendarRepeats(today);
    _repeatChecking = key;
    _repeatCheckInFlight = operation;
    try {
      final created = await operation;
      final after = _store.calendarRevision(profile.account);
      final expected = key.$2 + (created.isEmpty ? 0 : 1);
      if (identical(_repeatCheckInFlight, operation) && after == expected) {
        _repeatChecked = (today, after);
      }
      return created;
    } finally {
      if (identical(_repeatCheckInFlight, operation)) {
        _repeatCheckInFlight = null;
        _repeatChecking = null;
      }
    }
  }

  Future<List<({EventItem source, EventItem next})>>
  _generateDueCalendarRepeats(DateTime date) async {
    final today = DateTime(date.year, date.month, date.day);
    final events = await readCalendarWindow(today, today);
    final due = events
        .where((event) => ModelCalendarRecurrence.isDue(event, today))
        .toList(growable: false);
    if (due.isEmpty) return const [];
    final created = <({EventItem source, EventItem next})>[];
    await _store.writeOfflineAtomically(
      profile: profile,
      assertActive: _ensureCurrent,
      operation: (read, write) async {
        final resource = TableNames.calendarEvents;
        for (final candidate in due) {
          final row = await read(resource, candidate.id);
          if (row == null) continue;
          final source = EventItem.fromJson(json: row);
          final next = ModelCalendarRecurrence.next(
            source,
            today,
            const Uuid().v4,
          );
          if (next == null) continue;
          await write(resource, next.id, {
            ...next.toJson(),
            Fields.account: profile.account,
            Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
          }, exists: false);
          await write(resource, source.id, {
            ...row,
            EventFields.repeatOptions: CalendarRepeatRule.once.key,
          }, exists: true);
          created.add((source: source, next: next));
        }
      },
    );
    return created;
  }

  Future<ModelEventCompletionResult> completeWithRecords({
    required String id,
    required DateTime recordedAt,
    required bool addToMemory,
    String? accountingId,
    String? pointsId,
    num? income,
    String incomeCategory = RecordCategories.uncategorized,
    num? expense,
    String expenseCategory = RecordCategories.uncategorized,
    int? points,
    String pointCategory = RecordCategories.uncategorized,
    bool Function()? canWriteLinkedRecords,
  }) async {
    await access.confirmActive(profile);
    var memorySaved = false;
    var memoryAlreadyExists = false;
    var status = CalendarCompletionStatus.completedNow;
    final hasLinkedRecords =
        income != null || expense != null || points != null;
    await _store.writeOfflineAtomically(
      profile: profile,
      assertActive: () {
        _ensureCurrent();
        if (hasLinkedRecords && canWriteLinkedRecords?.call() == false) {
          throw StateError('The selected home ledger changed.');
        }
      },
      operation: (read, write) async {
        final source = await read(TableNames.calendarEvents, id);
        if (source == null) {
          status = CalendarCompletionStatus.notFound;
          return;
        }
        if (source['is_completed'] == true) {
          status = CalendarCompletionStatus.alreadyCompleted;
          return;
        }
        final event = EventItem.fromJson(json: source);
        memoryAlreadyExists =
            addToMemory && await read(TableNames.memoryTrace, id) != null;
        if (addToMemory && !memoryAlreadyExists) {
          final memory = ServiceEventTransfer.calendarMemorySnapshot(
            event,
            recordedAt,
            profile.account,
          );
          await write(TableNames.memoryTrace, id, {
            ...memory.toJson(),
            ServiceMemoryThumbnail.field: await ServiceMemoryThumbnail.encode(
              memory.masterGraphUrl,
            ),
            Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
            'is_completed': false,
          }, exists: false);
          memorySaved = true;
        }
        Future<void> add({
          required bool isPoints,
          required String? accountId,
          required num value,
          required String category,
        }) async {
          final ledger = isPoints
              ? OfflineRecordKind.points
              : OfflineRecordKind.accounting;
          if (accountId == null) {
            throw StateError('offline_entry_account_required');
          }
          final account = await read(ledger.resource, accountId);
          if (!_usableLedger(account)) {
            throw StateError('offline_entry_account_required');
          }
          final entryId = const Uuid().v4();
          await write(ledger.child!.resource, entryId, {
            'id': entryId,
            'account_id': accountId,
            'type': isPoints ? 'points' : 'balance',
            'description': event.name,
            'event_id': id,
            'value': value,
            'primary_category': category,
            'group': '',
            'date': recordedAt.toUtc().toIso8601String(),
            'created_at': DateTime.now().toUtc().toIso8601String(),
            if (!isPoints)
              'currency':
                  parseOptionalStringValue(account?['main_currency']) ??
                  currencyList.first,
          }, exists: false);
        }

        if (income != null) {
          await add(
            isPoints: false,
            accountId: accountingId,
            value: income.abs(),
            category: incomeCategory,
          );
        }
        if (expense != null) {
          await add(
            isPoints: false,
            accountId: accountingId,
            value: -expense.abs(),
            category: expenseCategory,
          );
        }
        if (points != null) {
          await add(
            isPoints: true,
            accountId: pointsId,
            value: points,
            category: pointCategory,
          );
        }
        await write(TableNames.calendarEvents, id, {
          ...source,
          'is_completed': true,
        }, exists: true);
      },
    );
    if (status != CalendarCompletionStatus.completedNow) {
      return ModelEventCompletionResult.notCompleted(skippedStatus: status);
    }
    if (accountingId != null && (income != null || expense != null)) {
      invalidateLedgerStatistics(OfflineRecordKind.accounting, accountingId);
    }
    if (pointsId != null && points != null) {
      invalidateLedgerStatistics(OfflineRecordKind.points, pointsId);
    }
    return ModelEventCompletionResult(
      memorySaved: memorySaved,
      memoryAlreadyExists: memoryAlreadyExists,
      incomeSaved: income != null,
      expenseSaved: expense != null,
      pointsSaved: points != null,
    );
  }

  Future<void> saveMemory(EventItem item, {required bool isNew}) async {
    await access.confirmActive(profile);
    if (item.name.trim().isEmpty) {
      throw const EventSaveException(EventSaveError.missingName);
    }
    final previous = isNew
        ? null
        : await _row(OfflineRecordKind.memories, item.id);
    if (!isNew && previous == null) throw StateError('offline_record_missing');
    normalizeSavedEventDates(item);
    final thumbnail =
        previous?['master_graph_url'] == item.masterGraphUrl &&
            previous?[ServiceMemoryThumbnail.field] != null
        ? previous![ServiceMemoryThumbnail.field]
        : await ServiceMemoryThumbnail.encode(item.masterGraphUrl);
    await _store.putOffline(
      profile: profile,
      resource: OfflineRecordKind.memories.resource,
      id: item.id,
      data: {
        ...?previous,
        ...item.toJson(),
        ServiceMemoryThumbnail.field: thumbnail,
        Fields.account: profile.account,
        Fields.createdAt:
            previous?[Fields.createdAt] ??
            DateTime.now().toUtc().toIso8601String(),
        'is_completed': previous?['is_completed'] ?? false,
      },
      syncState: isNew
          ? LocalSyncState.localOnly
          : LocalSyncState.modifiedLocally,
      assertActive: _ensureCurrent,
      expectedExisting: !isNew,
    );
  }

  Future<void> addCalendarMemory(
    String id,
    DateTime day, {
    required bool replaceExisting,
  }) async {
    await access.confirmActive(profile);
    final source = await _row(OfflineRecordKind.calendar, id);
    if (source == null) throw StateError('offline_record_missing');
    final previous = replaceExisting
        ? await _row(OfflineRecordKind.memories, id)
        : null;
    final event = ServiceEventTransfer.calendarMemorySnapshot(
      EventItem.fromJson(json: source),
      day,
      profile.account,
    );
    await _store.putOffline(
      profile: profile,
      resource: OfflineRecordKind.memories.resource,
      id: id,
      data: {
        ...?previous,
        ...event.toJson(),
        ServiceMemoryThumbnail.field: await ServiceMemoryThumbnail.encode(
          event.masterGraphUrl,
        ),
        Fields.createdAt:
            previous?[Fields.createdAt] ??
            DateTime.now().toUtc().toIso8601String(),
        'is_completed': false,
      },
      syncState: replaceExisting
          ? LocalSyncState.modifiedLocally
          : LocalSyncState.localOnly,
      assertActive: _ensureCurrent,
      expectedExisting: replaceExisting,
    );
  }

  Future<void> delete(OfflineRecordKind kind, String id) async {
    _ensureCurrent();
    if (kind.isLedger) {
      await save(kind, {'is_valid': false}, id: id);
      return;
    }
    final accountId = kind.isEntry
        ? parseOptionalStringValue((await _row(kind, id))?['account_id'])
        : null;
    await _store.deleteOffline(
      profile: profile,
      resource: kind.resource,
      id: id,
      assertActive: _ensureCurrent,
    );
    if (accountId != null) invalidateLedgerStatistics(kind.parent!, accountId);
  }

  Future<Map<String, dynamic>?> _row(OfflineRecordKind kind, String id) {
    profile.requireResource(kind.resource);
    return _store.readOnlyRow(
      owner: profile.account,
      resource: kind.resource,
      id: id,
    );
  }

  static Set<String> _fields(OfflineRecordKind kind) => {
    kind.title,
    if (kind.isEvent) ...{
      'description',
      'location',
      'start_date',
      'end_date',
      'start_time',
      'end_time',
      'is_completed',
    },
    if (kind.isLedger) ...{
      'category',
      'is_valid',
      'master_graph_url',
      'thumbnail_base64',
    },
    if (kind.isEntry) ...{
      'date',
      'value',
      'primary_category',
      'group',
      'event_id',
    },
    if (kind.needsCurrency) kind.isLedger ? 'main_currency' : 'currency',
  };
}
