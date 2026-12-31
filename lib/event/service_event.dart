import 'dart:async';
import 'package:life_pilot/utils/paged_row_reader.dart';

import 'package:life_pilot/event/event_date_range.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/event_delete_exception.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_publication.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/event/model_memory_browser_page.dart';
import 'package:life_pilot/event/service_memory_thumbnail.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/event/model_event_search_query.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/event/model_local_event_query.dart';
import 'package:life_pilot/calendar/repository_calendar_memory_status.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/event_city_normalizer.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/event/model_event_import.dart';
import 'package:life_pilot/utils/text_normalization.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/repository_cloud_gateway.dart';
import 'package:life_pilot/utils/repository_event_cloud_operations.dart';

class ServiceEvent {
  Future<MemoryBrowserPage> browseMemories({
    required String owner,
    required DataStorageLocation storage,
    required EventSearchLabels labels,
    required String keywords,
    DateTime? from,
    DateTime? to,
    String? city,
    Set<String>? cities,
    required int limit,
    required int offset,
  }) async {
    if (storage == DataStorageLocation.local) {
      final store = LocalDataStore.instance;
      final page = await store.readMemoryBrowserPage(
        owner: owner,
        search: ModelOfflineMemorySearch(
          keywords: keywords,
          labels: labels,
          start: from,
          end: to,
        ),
        offset: offset,
        limit: limit + 1,
        city: city,
        cities: cities,
        includeCounts: offset == 0,
      );
      return (
        events: List<EventItem>.unmodifiable(
          page.rows.take(limit).map(_decodeEventRow),
        ),
        cities: page.cityCounts,
        total: page.total,
        hasMore: page.rows.length > limit,
      );
    }
    final result = await supabase.rpc(
      cities == null
          ? 'get_my_memory_browser_thumbnail_page'
          : 'get_my_memory_browser_thumbnail_page_for_cities',
      params: {
        'p_expected_email': owner,
        'p_terms': ModelEventSearchQuery(keywords).databaseTerms,
        'p_labels': {
          'free': labels.free.toLowerCase(),
          'pay': labels.pay.toLowerCase(),
          'outdoor': labels.outdoor.toLowerCase(),
          'indoor': labels.indoor.toLowerCase(),
        },
        'p_from': from?.formatDateString(),
        'p_to': to?.formatDateString(),
        if (cities == null) 'p_city': city else 'p_cities': cities.toList(),
        'p_limit': limit,
        'p_offset': offset,
      },
    );
    if (result is! Map) {
      throw const FormatException('Invalid memory browser page');
    }
    return decodeMemoryBrowserPage(result, _decodeEventRow);
  }

  Future<EventItem> readMemoryDetail({
    required String owner,
    required DataStorageLocation storage,
    required String id,
  }) async {
    final row = storage == DataStorageLocation.local
        ? await LocalDataStore.instance.readOnlyRow(
            owner: owner,
            resource: TableNames.memoryTrace,
            id: id,
          )
        : await supabase.rpc(
            'get_my_memory_browser_detail',
            params: {'p_expected_email': owner, 'p_id': id},
          );
    if (row is! Map) throw StateError('Memory unavailable');
    final image = row['master_graph_url'];
    if (image is String && row[ServiceMemoryThumbnail.field] == null) {
      unawaited(_backfillMemoryThumbnail(owner, storage, id, image));
    }
    return _decodeEventRow(Map<String, dynamic>.from(row));
  }

  Future<void> _backfillMemoryThumbnail(
    String owner,
    DataStorageLocation storage,
    String id,
    String image,
  ) async {
    try {
      final thumbnail = await ServiceMemoryThumbnail.encode(image);
      if (thumbnail == null) return;
      void assertCurrent() {
        if (supabase.auth.currentUser?.email?.trim().toLowerCase() !=
            owner.trim().toLowerCase()) {
          throw StateError('Memory account changed');
        }
      }

      assertCurrent();
      if (storage == DataStorageLocation.local) {
        await LocalDataStore.instance.backfillMemoryThumbnail(
          owner: owner,
          id: id,
          expectedImage: image,
          thumbnail: thumbnail,
          assertCurrent: assertCurrent,
        );
      } else {
        await supabase.rpc(
          'backfill_my_memory_thumbnail',
          params: {
            'p_expected_email': owner,
            'p_id': id,
            'p_original_sha256': ServiceMemoryThumbnail.fingerprint(image),
            'p_thumbnail': thumbnail,
          },
        );
      }
    } catch (_) {
      // A derived image must never block opening the original record.
    }
  }

  ServiceEvent({RepositoryEventCloudOperations? cloudOperations})
    : _cloudOperations = cloudOperations ?? RepositoryEventCloudOperations();

  final RepositoryEventCloudOperations _cloudOperations;

  // Controllers already know the active storage mode. Do not open the native
  // local database just to decide whether a cloud query should use it.
  Future<bool> _usesLocalStorage(
    String tableName,
    String? owner,
    DataStorageLocation? storageLocation,
  ) async {
    if ((tableName != TableNames.calendarEvents &&
            tableName != TableNames.memoryTrace) ||
        owner == null ||
        owner.isEmpty) {
      return false;
    }
    return (storageLocation ??
            await LocalDataStore.instance.preferredLocation(owner)) ==
        DataStorageLocation.local;
  }

  static DateTime? _lastCleanupRequestDate;
  static Future<void>? _cleanupRequest;

  bool get _isCurrentUserAdmin =>
      supabase.auth.currentUser?.appMetadata['role'] == AuthConstants.adminRole;

  Future<Set<String>> calendarMemoryIds({
    required String account,
    required Set<String> ids,
    DataStorageLocation? storage,
  }) async {
    if (ids.isEmpty) return {};
    if (await _usesLocalStorage(TableNames.memoryTrace, account, storage)) {
      return LocalDataStore.instance.existingRecordIds(
        owner: account,
        resource: TableNames.memoryTrace,
        ids: ids,
      );
    }
    return const RepositoryCalendarMemoryStatus().cloudIds(account, ids);
  }

  Future<List<String>> getCompletedCalendarEventIds({
    required String account,
    Set<String>? pendingEventIds,
  }) async {
    final normalizedAccount = normalizeText(account);
    if (normalizedAccount.isEmpty) return const [];

    if (pendingEventIds?.isEmpty == true) return const [];
    final client = supabase;
    final session = client.auth.currentSession;
    if (normalizeText(session?.user.email) != normalizedAccount) {
      return const [];
    }
    final query = client
        .from(TableNames.calendarEvents)
        .select(Fields.id)
        .eq('is_completed', true);
    final List<dynamic> response;
    if (pendingEventIds == null) {
      response = await query;
    } else {
      // Keep each filter small enough for a request URL, even on devices
      // that allow many reminders to be scheduled at once.
      final ids = pendingEventIds.toList(growable: false);
      const batchSize = 80;
      response = [];
      for (var offset = 0; offset < ids.length; offset += batchSize) {
        if (client.auth.currentSession?.accessToken != session?.accessToken) {
          return const [];
        }
        response.addAll(
          await query.inFilter(
            Fields.id,
            ids.skip(offset).take(batchSize).toList(growable: false),
          ),
        );
      }
    }

    return response
        .map(
          (row) => parseOptionalStringValue(
            (row as Map<String, dynamic>)[Fields.id],
          ),
        )
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
  }

  Future<MapCoordinateBackfillResult> backfillMapCoordinates({
    required String tableName,
    int offset = 0,
  }) async {
    final response = await _cloudOperations.backfillCoordinates(
      tableName: tableName,
      offset: offset,
      backend: () => apiCloud.post('/external/map-geocode/backfill', {
        'table_name': tableName,
        'limit': 25,
        'offset': offset,
      }),
    );
    return MapCoordinateBackfillResult.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }

  Future<void> _cleanupRecommendedEventsOncePerDay(DateTime today) async {
    if (_lastCleanupRequestDate == today) return;
    final activeRequest = _cleanupRequest;
    if (activeRequest != null) return activeRequest;

    final request = () async {
      try {
        await RepositoryCloudGateway().rpc('life_pilot_run_daily_cleanup');
        _lastCleanupRequestDate = today;
      } catch (error, stackTrace) {
        logger.e(
          'Daily recommended event cleanup failed',
          error: error,
          stackTrace: stackTrace,
        );
      } finally {
        _cleanupRequest = null;
      }
    }();
    _cleanupRequest = request;
    return request;
  }

  // 📌 取得推薦事件
  Future<List<EventItem>?> getEvents({
    required String tableName,
    DateTime? dateS,
    DateTime? dateE,
    String? id,
    String? inputUser,
    DataStorageLocation? storageLocation,
    int? limit,
    int offset = 0,
    bool Function()? shouldContinue,
  }) async {
    if (shouldContinue?.call() == false) return [];
    final today = DateTimeFormatter.dateOnly(DateTime.now());
    if (tableName == TableNames.recommendEvents) {
      unawaited(_cleanupRecommendedEventsOncePerDay(today));
    }
    final inputDateS =
        (dateS ??
                (tableName == TableNames.memoryTrace
                    ? DateTime(
                        today.year,
                        today.month,
                        today.day,
                      ).subtract(const Duration(days: 29))
                    : today))
            .formatDateString();
    final inputDateE =
        (dateE ?? DateTime(today.year + 2, today.month, today.day))
            .formatDateString();

    final useLocal = await _usesLocalStorage(
      tableName,
      inputUser,
      storageLocation,
    );
    if (shouldContinue?.call() == false) return [];
    if (useLocal) {
      final queryStart =
          dateS ??
          (tableName == TableNames.memoryTrace
              ? today.subtract(const Duration(days: 29))
              : today);
      final queryEnd =
          dateE ?? DateTime(today.year + 2, today.month, today.day);
      final Map<String, dynamic>? exact = id == null || id.isEmpty
          ? null
          : await LocalDataStore.instance.readOnlyRow(
              owner: inputUser!,
              resource: tableName,
              id: id,
            );
      final localRows = exact == null
          ? await LocalDataStore.instance
                .eventRowsInRange(
                  owner: inputUser!,
                  resource: tableName,
                  start: queryStart,
                  end: queryEnd,
                )
                .timeout(const Duration(seconds: 15))
          : <Map<String, dynamic>>[exact];
      if (shouldContinue?.call() == false) return [];
      final selected = ModelLocalEventQuery.iterate(
        tableName == TableNames.calendarEvents
            ? localRows
                  .where((row) {
                    final owner = normalizeStringValue(row[Fields.account]);
                    return owner.isEmpty ||
                        owner == normalizeStringValue(inputUser);
                  })
                  .toList(growable: false)
            : localRows,
        start: queryStart,
        end: queryEnd,
        id: id,
        offset: offset,
        limit: limit,
        shouldContinue: shouldContinue,
      );
      final events = selected.toList();
      return shouldContinue?.call() == false ? [] : events;
    }

    try {
      final payload = <String, dynamic>{
        'table_name': tableName,
        'inputid': id,
        'inputdates': inputDateS,
        'inputdatee': inputDateE,
        if (tableName != TableNames.recommendEvents &&
            tableName != TableNames.recommendPlaces)
          'inputuser': inputUser,
      };
      if (limit != null) {
        payload['inputlimit'] = limit;
        payload['inputoffset'] = offset;
      }
      Future<List<dynamic>> fetchRows(int pageOffset, int pageLimit) async {
        final response = await supabase.rpc(
          'get_filtered_$tableName',
          params: {
            'payload': {
              ...payload,
              'inputlimit': pageLimit,
              'inputoffset': pageOffset,
            },
          },
        );
        return response as List<dynamic>;
      }

      final response = limit == null
          ? await supabase.rpc(
              'get_filtered_$tableName',
              params: {'payload': payload},
            )
          : await readPagedRows(
              fetch: fetchRows,
              offset: offset,
              limit: limit,
              shouldContinue: shouldContinue,
            );
      if (shouldContinue?.call() == false) return [];

      final rows = (response as List).cast<Map<String, dynamic>>();
      final reviewMetadata =
          (tableName == TableNames.recommendEvents ||
              tableName == TableNames.recommendPlaces)
          ? await _readMissingRecommendationReviewMetadata(
              tableName,
              rows,
              shouldContinue,
            )
          : const <String, Map<String, dynamic>>{};
      if (shouldContinue?.call() == false) return [];
      final events = rows.map((row) {
        final metadata = reviewMetadata[row[Fields.id]?.toString()];
        return _decodeEventRow(metadata == null ? row : {...row, ...metadata});
      }).toList();
      if (tableName != TableNames.calendarEvents ||
          dateS == null ||
          dateE == null ||
          dateE.difference(dateS).inDays > 60 ||
          id != null ||
          limit != null ||
          offset != 0 ||
          inputUser == null ||
          inputUser.trim().toLowerCase() !=
              supabase.auth.currentUser?.email?.trim().toLowerCase()) {
        return events;
      }
      final byOwnerAndId = {
        for (final event in events) (event.account, event.id): event,
      };
      try {
        const pageSize = 300;
        final start = DateTime(dateS.year, dateS.month, dateS.day);
        final end = DateTime(dateE.year, dateE.month, dateE.day + 1);
        for (var from = 0; shouldContinue?.call() != false; from += pageSize) {
          final page =
              await supabase
                      .rpc(
                        'get_my_editable_calendar_events',
                        params: {
                          'p_start': start.toUtc().toIso8601String(),
                          'p_end': end.toUtc().toIso8601String(),
                        },
                      )
                      .order('start_date')
                      .order('id')
                      .order('account')
                      .range(from, from + pageSize - 1)
                  as List;
          if (shouldContinue?.call() == false) return [];
          for (final row in page) {
            final event = _decodeEventRow(Map<String, dynamic>.from(row as Map))
              ..sharedCalendarEditable = true;
            byOwnerAndId[(event.account, event.id)] = event;
          }
          if (page.length < pageSize) break;
        }
      } on PostgrestException catch (error) {
        // An app deployed before the additive migration remains read-only.
        if (error.code != 'PGRST202') rethrow;
      }
      return shouldContinue?.call() == false
          ? []
          : byOwnerAndId.values.toList(growable: false);
    } catch (ex, st) {
      logger.e(ex, stackTrace: st);
      rethrow;
    }
  }

  Future<Map<String, Map<String, dynamic>>>
  _readMissingRecommendationReviewMetadata(
    String table,
    List<Map<String, dynamic>> rows,
    bool Function()? shouldContinue,
  ) async {
    // Older list projections omit the migration-added review columns.
    final isAdmin = _isCurrentUserAdmin;
    final projectedCovers = <String, String>{};
    for (final row in rows) {
      if (row[Fields.id] == null || row['launch_reviewed_cover'] is bool) {
        continue;
      }
      final image = row[EventFields.masterGraphUrl];
      final cover = image is String ? recommendationInlineCover(image) : null;
      if (cover != null && cover.isNotEmpty) {
        projectedCovers[row[Fields.id].toString()] = cover;
      }
    }
    final ids = {
      for (final row in rows)
        if (row[Fields.id] != null &&
            ((isAdmin && row['launch_preexisting_recommendation'] is! bool) ||
                projectedCovers.containsKey(row[Fields.id].toString())))
          row[Fields.id].toString(),
    }.toList(growable: false);
    final metadata = <String, Map<String, dynamic>>{};
    const batchSize = 100;
    try {
      for (var start = 0; start < ids.length; start += batchSize) {
        if (shouldContinue?.call() == false ||
            (isAdmin && !_isCurrentUserAdmin)) {
          break;
        }
        final batch = ids.skip(start).take(batchSize).toList(growable: false);
        final includeCover = batch.any(projectedCovers.containsKey);
        final columns = isAdmin
            ? 'id,source,launch_preexisting_recommendation,launch_reuse_credit'
            : 'id';
        final result = await supabase
            .from(table)
            .select(
              '$columns,launch_reviewed_cover${includeCover ? ',master_graph_url' : ''}',
            )
            .inFilter(Fields.id, batch);
        for (final row in result) {
          final id = row[Fields.id].toString();
          final cover = projectedCovers[id];
          final safeMetadata = Map<String, dynamic>.of(row)
            ..remove(EventFields.masterGraphUrl)
            ..remove('launch_reviewed_cover');
          if (cover != null) {
            safeMetadata['launch_reviewed_cover'] =
                row['launch_reviewed_cover'] == true &&
                row[EventFields.masterGraphUrl] == cover;
          }
          metadata[id] = safeMetadata;
        }
      }
    } on PostgrestException catch (error, stackTrace) {
      // The recommendations remain readable without the optional admin action.
      logger.w(
        'Could not read recommendation review metadata',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return metadata;
  }

  EventItem _decodeEventRow(Map<String, dynamic> row) {
    final event = EventItem.fromJson(json: row);
    event.startDate = event.startDate?.toLocal();
    event.endDate = event.endDate?.toLocal();
    return event;
  }

  Future<List<EventItem>> loadExcelExport({
    required String tableName,
    required String? account,
    required DataStorageLocation storage,
  }) async {
    if (await _usesLocalStorage(tableName, account, storage)) {
      return await getEvents(
            tableName: tableName,
            inputUser: account,
            storageLocation: storage,
          ) ??
          const [];
    }
    final today = DateTimeFormatter.dateOnly(DateTime.now());
    final start = tableName == TableNames.memoryTrace
        ? today.subtract(const Duration(days: 29))
        : today;
    final response = await supabase.rpc(
      'get_event_excel_export',
      params: {
        'p_table': tableName,
        'p_payload': {
          'table_name': tableName,
          'inputid': null,
          'inputdates': start.formatDateString(),
          'inputdatee': DateTime(
            today.year + 2,
            today.month,
            today.day,
          ).formatDateString(),
          if (tableName != TableNames.recommendEvents &&
              tableName != TableNames.recommendPlaces)
            'inputuser': account,
        },
      },
    );
    return (response as List)
        .map((row) => _decodeEventRow(Map<String, dynamic>.from(row as Map)))
        .toList(growable: false);
  }

  Future<void> importEvents({
    required String account,
    required String tableName,
    required DataStorageLocation storage,
    required Iterable<EventItem> rows,
    required Set<String> sourceIds,
    required bool Function() isCurrent,
  }) async {
    void checkScope() {
      if (!isCurrent()) throw StateError('Event import scope changed');
    }

    final parents = groupImportedEvents(rows);
    final ids = parents
        .map((event) => event.id)
        .where(sourceIds.contains)
        .toSet();
    checkScope();
    final existing = await findExistingImportIds(
      account: account,
      tableName: tableName,
      storage: storage,
      ids: ids,
      isCurrent: isCurrent,
    );
    final saved = <String>{...existing};
    for (final parent in parents) {
      checkScope();
      await saveEvent(
        currentAccount: account,
        tableName: tableName,
        event: parent,
        isNew: !saved.contains(parent.id),
      );
      saved.add(parent.id);
    }
  }

  Future<Set<String>> findExistingImportIds({
    required String account,
    required String tableName,
    required DataStorageLocation storage,
    required Set<String> ids,
    required bool Function() isCurrent,
  }) async {
    if (ids.isEmpty) return {};
    final existing = <String>{};
    final pending = ids.toList(growable: false);
    final local = await _usesLocalStorage(tableName, account, storage);
    const batchSize = 100;
    for (var offset = 0; offset < pending.length; offset += batchSize) {
      if (!isCurrent()) throw StateError('Event import scope changed');
      final batch = pending.skip(offset).take(batchSize);
      if (local) {
        for (final id in batch) {
          if (!isCurrent()) throw StateError('Event import scope changed');
          if (await LocalDataStore.instance.contains(
            owner: account,
            resource: tableName,
            id: id,
          )) {
            existing.add(id);
          }
        }
      } else {
        final result = await supabase
            .from(tableName)
            .select(Fields.id)
            .inFilter(Fields.id, batch.toList(growable: false));
        existing.addAll(result.map((row) => row[Fields.id].toString()));
      }
    }
    return existing;
  }

  // 💾 儲存（新增或更新）事件 + 排程通知
  Future<void> saveEvent({
    required String currentAccount,
    required EventItem event,
    required bool isNew,
    required String tableName,
    String? originalAccount,
    bool? originalIsApproved,
  }) async {
    try {
      _validateEvent(event: event);
      if (tableName == TableNames.recommendEvents) {
        event.city = EventCityNormalizer.normalize(event.city);
        for (final subEvent in event.subEvents) {
          subEvent.city = EventCityNormalizer.normalize(subEvent.city);
        }
      }
      if ((isNew || event.reminderOptions.isEmpty) &&
          tableName == TableNames.calendarEvents) {
        event.reminderOptions = [
          CalendarReminderOption.oneHour, // 事件開始前1小時
          CalendarReminderOption.sameDay8am,
          CalendarReminderOption.dayBefore8am, // 前一天早上8點
        ];
      }

      if (event.repeatOptions.key.isEmpty) {
        event.repeatOptions = CalendarRepeatRule.once;
      }

      normalizeSavedEventDates(event);

      final isRecommendedContent =
          tableName == TableNames.recommendEvents ||
          tableName == TableNames.recommendPlaces;
      if (isNew || !isRecommendedContent) {
        event.account = currentAccount;
        event.isApproved = false;
      } else if (_isCurrentUserAdmin) {
        // 管理者編輯或審核內容時保留投稿者，不接管作者身分。
        event.account = originalAccount?.trim().isNotEmpty == true
            ? originalAccount
            : event.account ?? currentAccount;
        event.isApproved = originalIsApproved ?? event.isApproved;
      } else {
        // 作者修改已公開內容後必須重新審核，修改期間不再公開。
        event.account = currentAccount;
        event.isApproved = false;
      }
      final isPersonalLocalResource =
          tableName == TableNames.calendarEvents ||
          tableName == TableNames.memoryTrace;
      final storageLocation = isPersonalLocalResource
          ? await LocalDataStore.instance.preferredLocation(currentAccount)
          : DataStorageLocation.cloud;
      final alreadyStoredLocally =
          isPersonalLocalResource &&
          await LocalDataStore.instance.contains(
            owner: currentAccount,
            resource: tableName,
            id: event.id,
          );
      final reclassified =
          isRecommendedContent &&
          !isNew &&
          _isCurrentUserAdmin &&
          event.reclassifyRecommendation;
      if (reclassified) {
        event.source = null;
        event.reuseCredit = null;
        event.isApproved = false;
        event.preexistingRecommendation = false;
      }
      final data = event.toJson();
      if (reclassified) {
        data['launch_preexisting_recommendation'] = false;
        data['launch_reuse_credit'] = null;
      }
      if (tableName == TableNames.memoryTrace) {
        data[ServiceMemoryThumbnail.field] =
            await ServiceMemoryThumbnail.encode(event.masterGraphUrl);
      }
      if (storageLocation == DataStorageLocation.local ||
          alreadyStoredLocally) {
        if (!isNew && tableName == TableNames.memoryTrace) {
          await LocalDataStore.instance.updateExistingMemory(
            owner: currentAccount,
            id: event.id,
            data: data,
          );
          return;
        }
        await LocalDataStore.instance.put(
          owner: currentAccount,
          resource: tableName,
          id: event.id,
          data: data,
          syncState: isNew && !alreadyStoredLocally
              ? LocalSyncState.localOnly
              : LocalSyncState.modifiedLocally,
        );
        return;
      }
      if (isNew) {
        await supabase.from(tableName).insert([data]);
      } else {
        var query = supabase
            .from(tableName)
            .update(data)
            .eq(Fields.id, data[Fields.id]);

        // 非系統管理員只能更新自己的事件
        if (!_isCurrentUserAdmin && data[Fields.account] != null) {
          query = query.eq(Fields.account, data[Fields.account]);
        }

        if (tableName == TableNames.memoryTrace) {
          final rows = await query
              .eq(Fields.account, currentAccount)
              .select(Fields.id);
          if (rows.isEmpty) throw StateError('Memory unavailable');
        } else if (isRecommendedContent && _isCurrentUserAdmin) {
          final row = await query
              .select('${EventFields.isApproved},${EventFields.source}')
              .single();
          // The server may unpublish an edited item or restore provenance.
          event.isApproved = row[EventFields.isApproved] == true;
          event.source = row[EventFields.source] as String?;
        } else {
          await query;
        }
      }
    } on PostgrestException catch (ex, stacktrace) {
      logger.e("saveEvent error", error: ex, stackTrace: stacktrace);
      if (ex.code == '23505') {
        throw const EventSaveException(EventSaveError.duplicate);
      }
      if (ex.message == 'recommendation_posting_suspended') {
        throw const EventSaveException(EventSaveError.postingSuspended);
      }
      if (ex.message == 'recommendation_standard_review_requires_clean_draft') {
        throw const EventSaveException(
          EventSaveError.standardReviewRequiresCleanDraft,
        );
      }
      if (ex.code == '42501') {
        throw const EventSaveException(EventSaveError.permissionDenied);
      }
      rethrow;
    } catch (ex, stacktrace) {
      logger.e("saveEvent error", error: ex, stackTrace: stacktrace);
      rethrow;
    }
  }

  Future<void> setCalendarReminders({
    required String account,
    required String id,
    required CalendarReminderSettings settings,
    required DataStorageLocation storage,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) throw StateError('Calendar account changed');
    if (storage == DataStorageLocation.local) {
      await LocalDataStore.instance.updateCalendarReminders(
        owner: account,
        id: id,
        settings: settings,
        assertCurrent: () {
          if (!isCurrent()) throw StateError('Calendar account changed');
        },
      );
      return;
    }
    final rows = await supabase
        .from(TableNames.calendarEvents)
        .update(calendarReminderFields(settings))
        .eq(Fields.id, id)
        .eq(Fields.account, account)
        .select(Fields.id);
    if (rows.isEmpty) {
      throw const EventSaveException(EventSaveError.permissionDenied);
    }
  }

  // ❌ 刪除推薦事件
  Future<void> deleteEvent({
    required String currentAccount,
    required EventItem event,
    required String tableName,
  }) async {
    try {
      final isPersonalLocalResource =
          tableName == TableNames.calendarEvents ||
          tableName == TableNames.memoryTrace;
      final storageLocation = isPersonalLocalResource
          ? await LocalDataStore.instance.preferredLocation(currentAccount)
          : DataStorageLocation.cloud;
      final existsLocally =
          isPersonalLocalResource &&
          await LocalDataStore.instance.contains(
            owner: currentAccount,
            resource: tableName,
            id: event.id,
          );
      if (storageLocation == DataStorageLocation.local) {
        if (!existsLocally) {
          throw StateError('Local event not found.');
        }
        await LocalDataStore.instance.delete(
          owner: currentAccount,
          resource: tableName,
          id: event.id,
        );
        return;
      }
      final isRecommendedContent =
          tableName == TableNames.recommendEvents ||
          tableName == TableNames.recommendPlaces;
      if (isRecommendedContent) {
        try {
          await supabase.rpc(
            'delete_my_recommended_content',
            params: {
              'p_kind': tableName == TableNames.recommendEvents
                  ? 'event'
                  : 'place',
              'p_id': event.id,
              'p_expected_account': currentAccount,
            },
          );
        } on PostgrestException catch (error) {
          if (error.code == 'P0001') {
            switch (error.message) {
              case 'recommended_content_published':
                throw const EventDeleteException(EventDeleteError.published);
              case 'recommended_content_previously_published':
                throw const EventDeleteException(
                  EventDeleteError.previouslyPublished,
                );
            }
          }
          rethrow;
        }
        return;
      }

      var query = supabase.from(tableName).delete().eq(Fields.id, event.id);

      // 非系統管理員只能刪自己的事件
      if (!_isCurrentUserAdmin || tableName == TableNames.memoryTrace) {
        query = query.eq(Fields.account, currentAccount);
      }

      final result = await query.select(Fields.id);

      if (result.isEmpty) {
        throw Exception("event not found");
      }
    } catch (ex, stacktrace) {
      logger.e("deleteEvent error", error: ex, stackTrace: stacktrace);
      rethrow;
    }
  }

  String _recommendationKind(String tableName) => switch (tableName) {
    TableNames.recommendEvents => 'event',
    TableNames.recommendPlaces => 'place',
    _ => throw ArgumentError.value(tableName, 'tableName'),
  };

  Future<void> unpublishOwnRecommendation({
    required String tableName,
    required String eventId,
    required String account,
  }) => RepositoryRecommendationPublication(supabase).unpublish(
    kind: _recommendationKind(tableName),
    id: eventId,
    account: account,
  );

  Future<RecommendationReportDetail?> readApprovalMaterials({
    required String eventId,
    required String tableName,
  }) => RepositoryRecommendationReview(
    supabase,
  ).readSubmission(_recommendationKind(tableName), eventId);

  Future<void> approvalEvent({
    required String eventId,
    required String tableName,
    required String version,
    required RecommendationMaterialReview review,
  }) async {
    await RepositoryRecommendationReview(supabase).publishSubmission(
      _recommendationKind(tableName),
      eventId,
      version,
      review,
    );
  }

  Future<void> updateLikeEvent({
    required EventItem event,
    required String account,
    String? tableName,
  }) async {
    if (tableName != TableNames.recommendEvents &&
        tableName != TableNames.recommendPlaces) {
      throw ArgumentError.value(
        tableName,
        'tableName',
        'Unsupported preference resource',
      );
    }
    await supabase.rpc(
      'set_recommended_content_preference',
      params: {
        'p_table_name': tableName,
        'p_content_id': event.id,
        'p_is_like': event.isLike == true,
        'p_is_dislike': event.isDislike == true,
      },
    );
  }

  // --- 私有方法 ---
  void _validateEvent({required EventItem event}) {
    if (event.name.isEmpty) {
      throw const EventSaveException(EventSaveError.missingName);
    }
  }
}

class MapCoordinateBackfillResult {
  final int saved;
  final int remaining;
  final int nextOffset;
  final double coveragePercent;

  const MapCoordinateBackfillResult({
    required this.saved,
    required this.remaining,
    required this.nextOffset,
    required this.coveragePercent,
  });

  factory MapCoordinateBackfillResult.fromJson(Map<String, dynamic> json) {
    return MapCoordinateBackfillResult(
      saved: parseIntValue(json['saved']),
      remaining: parseIntValue(json['remaining']),
      nextOffset: parseIntValue(json['next_offset']),
      coveragePercent: parseDoubleValue(json['coverage_percent']),
    );
  }
}
