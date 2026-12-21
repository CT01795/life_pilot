import 'dart:core';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/api.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/value_parser.dart';

class ClusterItem {
  final String id;
  final LatLng position;
  final List<EventItem> events;

  ClusterItem({required this.id, required this.position, required this.events});

  EventItem get single => events.first;

  static String _detectCountryHint(String location) {
    final l = location.trim();

    /// ======================
    /// 🇹🇼 TAIWAN（22 縣市）
    /// ======================
    if (RegExp(
      r'(台灣|臺灣|Taiwan|'
      r'台北|臺北|Taipei|新北|New Taipei|基隆|Keelung|桃園|Taoyuan|新竹|Hsinchu|苗栗|Miaoli|'
      r'台中|臺中|Taichung|彰化|Changhua|南投|Nantou|'
      r'雲林|Yunlin|嘉義|Chiayi|'
      r'台南|Tainan|臺南|高雄|Kaohsiung|'
      r'屏東|Pingtung|'
      r'宜蘭|Yilan|花蓮|Hualien|台東|臺東|Taitung|'
      r'澎湖|Penghu|金門|Kinmen|連江|Lienchiang|馬祖|Matsu)',
    ).hasMatch(l)) {
      return ',TW'; //',Taiwan';
    }

    /// ======================
    /// 🇯🇵 JAPAN
    /// ======================
    // 日本熱門城市 / 縣市 / 景點
    if (RegExp(
      r'(東京|大阪|京都|奈良|神戸|横浜|名古屋|札幌|函館|小樽|旭川|'
      r'福岡|博多|九州|長崎|佐世保|大分|別府|由布院|'
      r'沖縄|那覇|石垣|宮古島|'
      r'広島|宮島|岡山|倉敷|下関|'
      r'金沢|富山|高山|白川郷|'
      r'松本|上高地|軽井沢|草津|'
      r'箱根|熱海|伊豆|鎌倉|江ノ島|'
      r'河口湖|富士|'
      r'仙台|山形|福島|青森|弘前|'
      r'秋田|盛岡|岩手|'
      r'徳島|高松|松山|今治|'
      r'高知|'
      r'鳥取|米子|出雲|松江|'
      r'熊本|阿蘇|鹿児島|指宿|'
      r'宮崎)',
    ).hasMatch(l)) {
      return ',JP'; //',Japan';
    }

    /// ======================
    /// 🇨🇳 CHINA（常見城市）
    /// ======================
    if (RegExp(
      r'(北京|上海|广州|深圳|'
      r'杭州|苏州|南京|无锡|'
      r'成都|重庆|西安|武汉|'
      r'天津|青岛|厦门|福州|'
      r'长沙|郑州|合肥|南昌)',
    ).hasMatch(l)) {
      return ',CN'; //',China';
    }

    /// ======================
    /// 🇰🇷 SOUTH KOREA
    /// ======================
    if (RegExp(r'[가-힣]').hasMatch(l) ||
        RegExp(
          r'(서울|부산|인천|대구|대전|광주|울산|'
          r'수원|성남|용인|'
          r'제주|서귀포)',
        ).hasMatch(l)) {
      return ',KR'; //',South Korea';
    }

    /// ======================
    /// 🇭🇰 HONG KONG
    /// ======================
    if (RegExp(r'(Hong Kong|香港)').hasMatch(l)) {
      return ',HK'; //',Hong Kong';
    }

    /// ======================
    /// 🇸🇬 SINGAPORE
    /// ======================
    if (RegExp(r'(新加坡|Singapore)').hasMatch(l)) {
      return ',SG'; //',Singapore';
    }

    /// ======================
    /// 🇹🇭 THAILAND
    /// ======================
    if (RegExp(r'(曼谷|清迈|普吉|芭提雅|Bangkok|Chiang\s?Mai|Phuket)').hasMatch(l)) {
      return ',TH'; //',Thailand';
    }

    /// ======================
    /// 🇺🇸 USA（常見城市）
    /// ======================
    if (RegExp(
      r'(New\s?York|Los\s?Angeles|San\s?Francisco|'
      r'Seattle|Chicago|Boston|'
      r'CA|NY|TX|WA|IL)',
    ).hasMatch(l)) {
      return ',US'; //',USA';
    }

    /// 🇬🇧 UK
    if (RegExp(r'(London|Manchester|Birmingham|Liverpool|Leeds)').hasMatch(l)) {
      return ',GB'; //',UK';
    }

    /// 🇫🇷 France
    if (RegExp(r'(Paris|Lyon|Marseille|Nice)').hasMatch(l)) {
      return ',FR'; //',France';
    }

    /// 🇩🇪 Germany
    if (RegExp(r'(Berlin|Munich|München|Frankfurt|Hamburg)').hasMatch(l)) {
      return ',DE'; //',Germany';
    }

    /// 🇮🇹 Italy
    if (RegExp(
      r'(Rome|Roma|Milan|Milano|Venice|Venezia|Florence)',
    ).hasMatch(l)) {
      return ',IT'; //',Italy';
    }

    /// 🇪🇸 Spain
    if (RegExp(r'(Madrid|Barcelona|Valencia|Seville)').hasMatch(l)) {
      return ',ES'; //',Spain';
    }

    /// 🇦🇺 Australia
    if (RegExp(r'(Sydney|Melbourne|Brisbane|Perth)').hasMatch(l)) {
      return ',AU'; //',Australia';
    }

    /// 🇨🇦 Canada
    if (RegExp(r'(Toronto|Vancouver|Montreal|Calgary)').hasMatch(l)) {
      return ',CA'; //',Canada';
    }

    return ''; // 無法判斷時不附加國家代碼
  }

  static Future<Map<String, double>> getLatLngFromAddressCommon({
    required String locationDisplay,
  }) async {
    try {
      final tmpLocationDisplay = locationDisplay.split("．");
      // 優先使用資料庫中既有的經緯度
      final cityLike = tmpLocationDisplay[0];
      final locationLike = tmpLocationDisplay.length > 1
          ? tmpLocationDisplay[1]
          : tmpLocationDisplay[0];
      final currentCountry = _detectCountryHint(tmpLocationDisplay[0]);
      final address = tmpLocationDisplay[0].trim();
      if (address.isEmpty && currentCountry.isEmpty) {
        return {};
      }
      final accessToken = supabase.auth.currentSession?.accessToken;
      if (accessToken == null || accessToken.isEmpty) {
        logger.w('Skip geocoding because the user session is unavailable');
        return {};
      }

      final query = '$address$currentCountry';
      final cached = await supabase.rpc(
        'life_pilot_resolve_cached_address',
        params: {
          'p_city_like': cityLike,
          'p_location_like': locationLike,
          'p_country_like': null,
          'p_query': query,
        },
      );
      if (cached is Map) {
        if (cached['lat'] is num && cached['lng'] is num) {
          return {
            'lat': parseDoubleValue(cached['lat']),
            'lng': parseDoubleValue(cached['lng']),
          };
        }
        // The empty object is a cached negative result.
        if (cached.isEmpty) return {};
        throw const FormatException('Invalid cached address response');
      }
      if (cached != null) {
        throw const FormatException('Invalid cached address response');
      }
      final response = await apiCloud.post('/external/geocode', {
        'query': query,
      }, bearerToken: accessToken);
      if (response is Map && response['lat'] is num && response['lng'] is num) {
        return {
          "lat": parseDoubleValue(response['lat']),
          "lng": parseDoubleValue(response['lng']),
        };
      }
      return {};
    } catch (e) {
      logger.e(e);
      return {};
    }
  }

  static Future<EventViewModel> getLatLngFromAddressView(
    EventViewModel event,
  ) async {
    if (event.lat != null && event.lng != null) {
      return event;
    }
    Map tmpMap = await ClusterItem.getLatLngFromAddressCommon(
      locationDisplay: event.locationDisplay,
    ); //.split("．")[0]
    event.lat = tmpMap["lat"];
    event.lng = tmpMap["lng"];
    return event;
  }

  static Future<EventItem> getLatLngFromAddressItem(EventItem event) async {
    if (event.lat != null && event.lng != null) {
      return event;
    }
    Map tmpMap = await ClusterItem.getLatLngFromAddressCommon(
      locationDisplay: "${event.city}．${event.location}",
    ); // ${event.location}
    event.lat = tmpMap["lat"];
    event.lng = tmpMap["lng"];
    return event;
  }

  static Future<List<EventItem>> getLatLngFromAddressItems(
    List<EventItem> events,
  ) async {
    final pending = <(int, String)>[];
    final cacheInputs = <Map<String, Object?>>[];
    final unresolvedIndexes = <int>[];
    for (var index = 0; index < events.length; index++) {
      final event = events[index];
      if (event.lat != null && event.lng != null) continue;
      final location = '${event.city}．${event.location}';
      final parts = location.split('．');
      unresolvedIndexes.add(index);
      cacheInputs.add({
        'city_like': parts.first,
        'location_like': parts.length > 1 ? parts[1] : parts.first,
        'country_like': null,
      });
    }
    const cacheBatchSize = 100;
    for (
      var offset = 0;
      offset < cacheInputs.length;
      offset += cacheBatchSize
    ) {
      final end = offset + cacheBatchSize < cacheInputs.length
          ? offset + cacheBatchSize
          : cacheInputs.length;
      final inputs = cacheInputs.sublist(offset, end);
      final cached = await supabase.rpc(
        'search_lat_lng_batch',
        params: {'p_queries': inputs},
      );
      if (cached is! List || cached.length != inputs.length) {
        throw const FormatException('Invalid geocode cache batch response');
      }
      for (var resultIndex = 0; resultIndex < cached.length; resultIndex++) {
        final eventIndex = unresolvedIndexes[offset + resultIndex];
        final event = events[eventIndex];
        final result = cached[resultIndex];
        if (result is Map && result['lat'] is num && result['lng'] is num) {
          event.lat = parseDoubleValue(result['lat']);
          event.lng = parseDoubleValue(result['lng']);
          continue;
        }
        final parts = '${event.city}．${event.location}'.split('．');
        final address = parts.first.trim();
        final query = '$address${_detectCountryHint(parts.first)}';
        if (query.isNotEmpty) pending.add((eventIndex, query));
      }
    }
    if (pending.isEmpty) return events;
    final token = supabase.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) return events;

    const batchSize = 25;
    for (var offset = 0; offset < pending.length; offset += batchSize) {
      final end = offset + batchSize < pending.length
          ? offset + batchSize
          : pending.length;
      final batch = pending.sublist(offset, end);
      final response = await apiCloud.post('/external/geocode-batch', {
        'queries': batch.map((entry) => entry.$2).toList(growable: false),
      }, bearerToken: token);
      final results = response is Map ? response['results'] : null;
      if (results is! List || results.length != batch.length) {
        throw const FormatException('Invalid geocode batch response');
      }
      for (var index = 0; index < batch.length; index++) {
        final coordinates = results[index];
        if (coordinates is! Map ||
            coordinates['lat'] is! num ||
            coordinates['lng'] is! num) {
          continue;
        }
        final event = events[batch[index].$1];
        event.lat = parseDoubleValue(coordinates['lat']);
        event.lng = parseDoubleValue(coordinates['lng']);
      }
    }
    return events;
  }
}
