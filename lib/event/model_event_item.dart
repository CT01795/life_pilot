import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_tags.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/date_time.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/event_country.dart';
import 'package:life_pilot/utils/mapper.dart';
import 'package:uuid/uuid.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/json_object_list_parser.dart';
import 'package:life_pilot/utils/lazy_mapped_list.dart';

final _uuid = Uuid();

/// ===============================================================
/// 🧩 Base Interface
/// ===============================================================
abstract class EventBase {
  String get id;
  String? get masterGraphUrl;
  String? get masterUrl;
  DateTime? get startDate;
  DateTime? get endDate;
  TimeOfDay? get startTime;
  TimeOfDay? get endTime;
  String get country;
  String get city;
  String get location;
  String get name;
  String get type;
  String get description;
  //String get fee;
  String get unit;
  String? get account;
  CalendarRepeatRule get repeatOptions;
  List<CalendarReminderOption> get reminderOptions;
  bool get isCompleted;
  bool get isHoliday;
  bool get isTaiwanHoliday;
  bool get isApproved;
  num? get ageMin;
  num? get ageMax;
  bool? get isFree;
  num? get priceMin;
  num? get priceMax;
  bool? get isOutdoor;
  bool? get isLike;
  bool? get isDislike;
  int? get pageViews;
  int? get cardClicks;
  int? get saves;
  int? get registrationClicks;
  int? get likeCounts;
  int? get dislikeCounts;
  String? get source;
  double? get lat;
  double? get lng;
  double? get mapLat;
  double? get mapLng;
  List<EventItem> get subEvents;

  Map<String, dynamic> toJson();
}

/// ===============================================================
/// 🧩 Concrete Model
/// ===============================================================
class EventItem implements EventBase {
  @override
  String id;
  @override
  String? masterGraphUrl;

  /// Device-only presentation metadata, not part of the event payload.
  final String? offlineImageThumbnail;
  final bool hasUnprojectedImage;

  /// Read-side capability only. Never serialized into an event write.
  bool sharedCalendarEditable = false;
  @override
  String? masterUrl;
  @override
  DateTime? startDate;
  @override
  DateTime? endDate;
  @override
  TimeOfDay? startTime;
  @override
  TimeOfDay? endTime;
  @override
  String country;
  @override
  String city;
  @override
  String location;
  @override
  String name;
  @override
  String type;
  @override
  String description;
  @override
  String unit;
  @override
  String? account;
  @override
  CalendarRepeatRule repeatOptions;
  @override
  List<CalendarReminderOption> reminderOptions;
  @override
  bool isCompleted;
  @override
  bool isHoliday;
  @override
  bool isTaiwanHoliday;
  @override
  bool isApproved;
  @override
  num? ageMin;
  @override
  num? ageMax;
  @override
  bool? isFree;
  @override
  num? priceMin;
  @override
  num? priceMax;
  @override
  bool? isOutdoor;
  @override
  bool? isLike;
  @override
  bool? isDislike;
  @override
  int? pageViews;
  @override
  int? cardClicks;
  @override
  int? saves;
  @override
  int? registrationClicks;
  @override
  int? likeCounts;
  @override
  int? dislikeCounts;
  @override
  String? source;
  String? reuseCredit;
  bool reviewedCover = false;
  bool preexistingRecommendation;
  bool reclassifyRecommendation = false;

  /// Matches the facts-only draft required by the database transition guard.
  bool get isFactsOnlyRecommendation =>
      description.trim().isEmpty &&
      masterGraphUrl?.trim().isNotEmpty != true &&
      subEvents.isEmpty;

  bool get requiresReuseReview {
    // A reuse credit is display text, not evidence of the current review path.
    if (source?.trim().isNotEmpty == true) return true;
    if (!preexistingRecommendation) return false;
    final host = Uri.tryParse(masterUrl ?? '')?.host ?? '';
    final facebook = [
      'facebook.com',
      'fb.watch',
      'fb.com',
    ].any((domain) => host == domain || host.endsWith('.$domain'));
    return account?.trim().toLowerCase() ==
            AuthConstants.systemEventOwnerEmail ||
        (facebook &&
            (description.trim().isNotEmpty ||
                masterGraphUrl?.trim().isNotEmpty == true ||
                subEvents.isNotEmpty));
  }

  @override
  double? lat;
  @override
  double? lng;
  @override
  double? mapLat;
  @override
  double? mapLng;

  List<EventItem> _subEvents;

  @override
  List<EventItem> get subEvents => _subEvents;
  set subEvents(List<EventItem> itemList) => _subEvents = itemList;

  EventItem({
    String? id,
    this.masterGraphUrl,
    this.offlineImageThumbnail,
    this.hasUnprojectedImage = false,
    this.masterUrl,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    this.country = 'TW',
    this.city = '',
    this.location = '',
    this.name = '',
    this.type = '',
    this.description = '',
    this.unit = '',
    this.account,
    this.repeatOptions = CalendarRepeatRule.once,
    this.reminderOptions = const [CalendarReminderOption.dayBefore8am],
    this.isCompleted = false,
    this.isHoliday = false,
    this.isTaiwanHoliday = false,
    this.isApproved = false,
    this.ageMin,
    this.ageMax,
    this.isFree,
    this.priceMin,
    this.priceMax,
    this.isOutdoor,
    this.isLike,
    this.isDislike,
    this.pageViews,
    this.cardClicks,
    this.saves,
    this.registrationClicks,
    this.likeCounts,
    this.dislikeCounts,
    this.source,
    this.reuseCredit,
    this.preexistingRecommendation = false,
    this.lat,
    this.lng,
    this.mapLat,
    this.mapLng,
    List<EventItem>? subEvents,
  }) : id = id ?? _uuid.v4(),
       _subEvents = List<EventItem>.from(subEvents ?? []);

  // -------------------- JSON --------------------
  @override
  Map<String, dynamic> toJson() {
    return {
      Fields.id: id,
      EventFields.masterGraphUrl: masterGraphUrl,
      EventFields.masterUrl: masterUrl,
      EventFields.startDate: startDate?.formatDateString(),
      EventFields.endDate: endDate?.formatDateString(),
      EventFields.startTime: startTime?.formatTimeString(),
      EventFields.endTime: endTime?.formatTimeString(),
      EventFields.country: country,
      EventFields.city: city,
      EventFields.location: location,
      EventFields.name: name,
      EventFields.type: type,
      EventFields.description: description,
      //EventFields.fee: fee,
      EventFields.unit: unit,
      Fields.account: account,
      EventFields.repeatOptions: repeatOptions.key,
      EventFields.reminderOptions: reminderOptions
          .map((e) => CalendarReminderMapper.toKey(reminderOption: e))
          .toList(),
      'is_completed': isCompleted,
      EventFields.isHoliday: isHoliday,
      EventFields.isTaiwanHoliday: isTaiwanHoliday,
      EventFields.isApproved: isApproved,
      EventFields.ageMin: ageMin,
      EventFields.ageMax: ageMax,
      EventFields.isFree: isFree,
      EventFields.priceMin: priceMin,
      EventFields.priceMax: priceMax,
      EventFields.isOutdoor: isOutdoor,
      //EventFields.isLike: isLike,
      //EventFields.isDislike: isDislike,
      EventFields.pageViews: pageViews,
      EventFields.cardClicks: cardClicks,
      EventFields.saves: saves,
      EventFields.registrationClicks: registrationClicks,
      EventFields.likeCounts: likeCounts,
      EventFields.dislikeCounts: dislikeCounts,
      EventFields.source: source,
      EventFields.lat: lat,
      EventFields.lng: lng,
      EventFields.mapLat: mapLat,
      EventFields.mapLng: mapLng,
      EventFields.subEvents: subEvents.map((e) => e.toJson()).toList(),
    };
  }

  factory EventItem.fromJson({required Map<String, dynamic> json}) {
    final subEventsJson = parseJsonObjectList(json[EventFields.subEvents]);

    return EventItem(
        id: json[Fields.id] ?? _uuid.v4(),
        masterGraphUrl: json[EventFields.masterGraphUrl],
        offlineImageThumbnail: parseOptionalStringValue(
          json['thumbnail_base64'],
        ),
        hasUnprojectedImage: json['offline_image_omitted'] == true,
        masterUrl: json[EventFields.masterUrl],
        startDate: fromStringOrNull(json[EventFields.startDate]),
        endDate: fromStringOrNull(json[EventFields.endDate]),
        startTime: parseTimeOfDay(json[EventFields.startTime]),
        endTime: parseTimeOfDay(json[EventFields.endTime]),
        country: EventCountry.normalize(
          parseStringValue(json[EventFields.country]),
        ),
        city: parseStringValue(json[EventFields.city]),
        location: parseStringValue(json[EventFields.location]),
        name: parseStringValue(json[EventFields.name]),
        type: parseStringValue(json[EventFields.type]),
        description: parseStringValue(json[EventFields.description]),
        unit: parseStringValue(json[EventFields.unit]),
        account: json[Fields.account],
        repeatOptions: CalendarRepeatRuleExtension.fromKey(
          json[EventFields.repeatOptions],
        ),
        reminderOptions: EventItem.parseReminderOptions(
          jsonValue: json[EventFields.reminderOptions],
        ),
        isCompleted: json['is_completed'] == true,
        isHoliday: json[EventFields.isHoliday] == true,
        isTaiwanHoliday: json[EventFields.isTaiwanHoliday] == true,
        isApproved: json[EventFields.isApproved] == true,
        ageMin: json[EventFields.ageMin],
        ageMax: json[EventFields.ageMax],
        isFree: json[EventFields.isFree],
        priceMin: json[EventFields.priceMin],
        priceMax: json[EventFields.priceMax],
        isOutdoor: json[EventFields.isOutdoor],
        isLike: json[EventFields.isLike],
        isDislike: json[EventFields.isDislike],
        pageViews: json[EventFields.pageViews],
        cardClicks: json[EventFields.cardClicks],
        saves: json[EventFields.saves],
        registrationClicks: json[EventFields.registrationClicks],
        likeCounts: json[EventFields.likeCounts],
        dislikeCounts: json[EventFields.dislikeCounts],
        source: json[EventFields.source],
        reuseCredit: json['launch_reuse_credit'] as String?,
        preexistingRecommendation:
            json['launch_preexisting_recommendation'] == true,
        lat: tryParseDoubleValue(json[EventFields.lat]),
        lng: tryParseDoubleValue(json[EventFields.lng]),
        mapLat: tryParseDoubleValue(json[EventFields.mapLat]),
        mapLng: tryParseDoubleValue(json[EventFields.mapLng]),
      )
      ..reviewedCover = json['launch_reviewed_cover'] == true
      .._subEvents = DeferredList<EventItem>(
        subEventsJson.map(
          (row) =>
              () => EventItem.fromJson(json: row),
        ),
      );
  }

  // -------------------- copyWith --------------------
  EventItem copyWith({
    String? newId,
    String? newMasterGraphUrl,
    String? newMasterUrl,
    DateTime? newStartDate,
    DateTime? newEndDate,
    TimeOfDay? newStartTime,
    TimeOfDay? newEndTime,
    String? newCountry,
    String? newCity,
    String? newLocation,
    String? newName,
    String? newType,
    String? newDescription,
    //String? newFee,
    String? newUnit,
    String? newAccount,
    CalendarRepeatRule? newRepeatOptions,
    List<CalendarReminderOption>? newReminderOptions,
    bool? newIsCompleted,
    bool? newIsHoliday,
    bool? newIsTaiwanHoliday,
    bool? newIsApproved,
    num? newAgeMin,
    num? newAgeMax,
    bool? newIsFree,
    num? newPriceMin,
    num? newPriceMax,
    bool? newIsOutdoor,
    bool? newIsLike,
    bool? newIsDislike,
    int? newPageViews,
    int? newCardClicks,
    int? newSaves,
    int? newRegistrationClicks,
    int? newLikeCounts,
    int? newDislikeCounts,
    String? newSource,
    double? newLat,
    double? newLng,
    double? newMapLat,
    double? newMapLng,
    List<EventItem>? newSubEvents,
  }) {
    return EventItem(
        id: newId ?? id,
        subEvents: newSubEvents ?? _subEvents,
        masterGraphUrl: newMasterGraphUrl ?? masterGraphUrl,
        offlineImageThumbnail:
            newMasterGraphUrl == null || newMasterGraphUrl == masterGraphUrl
            ? offlineImageThumbnail
            : null,
        hasUnprojectedImage: newMasterGraphUrl == null && hasUnprojectedImage,
        masterUrl: newMasterUrl ?? masterUrl,
        startDate: newStartDate ?? startDate,
        endDate: newEndDate ?? endDate,
        startTime: newStartTime ?? startTime,
        endTime: newEndTime ?? endTime,
        country: newCountry ?? country,
        city: newCity ?? city,
        location: newLocation ?? location,
        name: newName ?? name,
        type: newType ?? type,
        description: newDescription ?? description,
        //fee: newFee ?? fee,
        unit: newUnit ?? unit,
        account: newAccount ?? account,
        repeatOptions: newRepeatOptions ?? repeatOptions,
        reminderOptions: newReminderOptions ?? reminderOptions,
        isCompleted: newIsCompleted ?? isCompleted,
        isHoliday: newIsHoliday ?? isHoliday,
        isTaiwanHoliday: newIsTaiwanHoliday ?? isTaiwanHoliday,
        isApproved: newIsApproved ?? isApproved,
        ageMin: newAgeMin ?? ageMin,
        ageMax: newAgeMax ?? ageMax,
        isFree: newIsFree ?? isFree,
        priceMin: newPriceMin ?? priceMin,
        priceMax: newPriceMax ?? priceMax,
        isOutdoor: newIsOutdoor ?? isOutdoor,
        isLike: newIsLike ?? isLike,
        isDislike: newIsDislike ?? isDislike,
        pageViews: newPageViews ?? pageViews,
        cardClicks: newCardClicks ?? cardClicks,
        saves: newSaves ?? saves,
        registrationClicks: newRegistrationClicks ?? registrationClicks,
        likeCounts: newLikeCounts ?? likeCounts,
        dislikeCounts: newDislikeCounts ?? dislikeCounts,
        source: newSource ?? source,
        reuseCredit: reuseCredit,
        preexistingRecommendation: preexistingRecommendation,
        lat: newLat ?? lat,
        lng: newLng ?? lng,
        mapLat: newMapLat ?? mapLat,
        mapLng: newMapLng ?? mapLng,
      )
      ..sharedCalendarEditable =
          sharedCalendarEditable &&
          (newId == null || newId == id) &&
          (newAccount == null || newAccount == account);
  }

  static List<CalendarReminderOption> parseReminderOptions({
    dynamic jsonValue,
  }) => CalendarReminderMapper.parseOptions(jsonValue);

  static DateTime? fromStringOrNull(String? date) {
    if (date == null || date.isEmpty) return null;
    return tryParseDateTimeValue(date, toLocal: true);
  }

  static TimeOfDay? parseTimeOfDay(String? time) => time?.parseToTimeOfDay();
}

class EventWithRow {
  final EventItem event;
  final int rowIndex;
  final DateTime visibleStart;
  final int startIndex;
  final int spanDays;
  final bool startsHere;
  final bool endsHere;

  /// Calendar-week snapshot. Logical placement belongs in Model; physical
  /// dimensions and pointer-to-column conversion stay in View.
  EventWithRow({
    required this.event,
    required this.rowIndex,
    required this.visibleStart,
    required this.startIndex,
    required this.spanDays,
    required this.startsHere,
    required this.endsHere,
  });

  DateTime dateAtOffset(int offset) =>
      visibleStart.add(Duration(days: offset.clamp(0, spanDays - 1)));
}

class EventViewModel {
  final EventItem event;
  final String id;
  final String name;
  final String? masterGraphUrl;
  final String dateRange;
  List<String> tags;
  final bool hasLocation;
  final String locationDisplay;
  final String? masterUrl;
  final String description;
  final String businessHours;
  final List<EventViewModel> subEvents;
  final bool canDelete;
  final DateTime? startDate;
  final DateTime? endDate;
  final num? ageMin;
  final num? ageMax;
  final bool? isFree;
  final num? priceMin;
  final num? priceMax;
  final bool? isOutdoor;
  final bool? isLike;
  final bool? isDislike;
  final int? pageViews;
  final int? cardClicks;
  final int? saves;
  final int? registrationClicks;
  final int? likeCounts;
  final int? dislikeCounts;
  final String? source;
  double? lat;
  double? lng;

  EventViewModel({
    required this.event,
    required this.id,
    required this.name,
    this.masterGraphUrl,
    required this.startDate,
    required this.endDate,
    required this.dateRange,
    required this.tags,
    required this.hasLocation,
    required this.locationDisplay,
    this.masterUrl,
    this.description = '',
    this.businessHours = '',
    this.subEvents = const [],
    this.canDelete = false,
    this.ageMin,
    this.ageMax,
    this.isFree,
    this.priceMin,
    this.priceMax,
    this.isOutdoor,
    this.isLike,
    this.isDislike,
    this.pageViews,
    this.cardClicks,
    this.saves,
    this.registrationClicks,
    this.likeCounts,
    this.dislikeCounts,
    this.source,
    this.lat,
    this.lng,
  });

  // These fields are immutable snapshots. Normalize the real date once rather
  // than parsing presentation text on every card/weather rebuild.
  late final DateTime? _startDay = startDate == null
      ? null
      : DateTimeFormatter.dateOnly(startDate!);

  DateTime get firstEventDate {
    final start = _startDay;
    if (start != null) return start;
    // Preserve legacy undated-view fallbacks, including their current-year rule.
    final now = DateTimeFormatter.dateOnly(DateTime.now());
    final tmpDate = DateTimeFormatter.formatDateRange(now, dateRange);
    return tryParseDateTimeValue(tmpDate) ?? now.add(const Duration(days: 1));
  }

  // ---------------------------------------------------------------------------
  // 🧩 UI 資料封裝
  // ---------------------------------------------------------------------------
  static EventViewModel buildEventViewModel({
    required EventItem event,
    required String parentLocation,
    required bool canDelete,
    bool showSubEvents = true,
    required AppLocalizations loc,
    required String tableName,
  }) {
    final locationDisplay = (event.city.isNotEmpty || event.location.isNotEmpty)
        ? '${event.city}．${event.location}'
        : '';

    String isFree = event.isFree == null
        ? ''
        : (event.isFree! ? loc.free : loc.pay);
    String isOutdoor = event.isOutdoor == null
        ? ''
        : (event.isOutdoor! ? loc.outdoor : loc.indoor);
    String ageRange = event.ageMin == null
        ? ''
        : "${event.ageMin}y~${event.ageMax == null ? '' : "${event.ageMax}y"}";
    String priceRange = event.priceMin == null
        ? ''
        : "\$${event.priceMin}~${event.priceMax == null ? '' : "\$${event.priceMax}"}";
    // 處理 tags
    final tags = ModelEventTags.firstThree([
      isFree,
      isOutdoor,
      ageRange,
      priceRange,
      event.type,
    ]);

    final businessHours = tableName == TableNames.recommendPlaces
        ? [
            event.startTime?.formatTimeString(),
            event.endTime?.formatTimeString(),
          ].whereType<String>().where((value) => value.isNotEmpty).join(' – ')
        : '';

    return EventViewModel(
      event: event,
      id: event.id,
      name: event.name,
      masterGraphUrl: event.masterGraphUrl,
      startDate: event.startDate,
      endDate: event.endDate,
      dateRange: tableName != TableNames.recommendPlaces
          ? '${DateTimeFormatter.formatEventDateTime(event, CalendarMisc.startToS)}'
                '${DateTimeFormatter.formatEventDateTime(event, CalendarMisc.endToE)}'
          : '',
      tags: tags,
      hasLocation:
          locationDisplay.isNotEmpty && locationDisplay != parentLocation,
      locationDisplay: locationDisplay,
      masterUrl: event.masterUrl,
      description: event.description,
      businessHours: businessHours,
      subEvents: showSubEvents
          ? LazyMappedList<EventItem, EventViewModel>(
              event.subEvents,
              (sub) => buildEventViewModel(
                event: sub,
                parentLocation: locationDisplay,
                canDelete: canDelete,
                showSubEvents: showSubEvents,
                loc: loc,
                tableName: tableName,
              ),
            )
          : const [],
      canDelete: canDelete,
      ageMin: event.ageMin,
      ageMax: event.ageMax,
      isFree: event.isFree,
      priceMin: event.priceMin,
      priceMax: event.priceMax,
      isOutdoor: event.isOutdoor,
      isLike: event.isLike,
      isDislike: event.isDislike,
      pageViews: event.pageViews,
      cardClicks: event.cardClicks,
      saves: event.saves,
      registrationClicks: event.registrationClicks,
      likeCounts: event.likeCounts,
      dislikeCounts: event.dislikeCounts,
      source: event.source,
      lat: event.lat,
      lng: event.lng,
    );
  }
}
