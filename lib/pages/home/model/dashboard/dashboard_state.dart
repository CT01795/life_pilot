import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/recommended_event.dart';
import 'package:life_pilot/pages/home/model/place/recommended_place.dart';

class DashboardState {
  final List<CalendarEvent> todayEvents;
  final List<RecommendedEvent> recommendEvents;
  final List<RecommendedPlace> recommendPlaces;
  final num accountingTotal;
  final num todayAccountingTotal;
  final String accountingCurrency;
  final int pointsTotal;
  final int todayPointsTotal;

  const DashboardState({
    required this.todayEvents,
    required this.recommendEvents,
    required this.recommendPlaces,
    required this.accountingTotal,
    required this.todayAccountingTotal,
    required this.accountingCurrency,
    required this.pointsTotal,
    required this.todayPointsTotal,
  });

  factory DashboardState.empty() {
    return const DashboardState(
      todayEvents: [],
      recommendEvents: [],
      recommendPlaces: [],
      accountingTotal: 0,
      todayAccountingTotal: 0,
      accountingCurrency: 'TWD',
      pointsTotal: 0,
      todayPointsTotal: 0,
    );
  }

  DashboardState copyWith({
    List<CalendarEvent>? todayEvents,
    List<RecommendedEvent>? recommendEvents,
    List<RecommendedPlace>? recommendPlaces,
    num? accountingTotal,
    num? todayAccountingTotal,
    String? accountingCurrency,
    int? pointsTotal,
    int? todayPointsTotal,
  }) {
    return DashboardState(
      todayEvents: todayEvents ?? this.todayEvents,
      recommendEvents: recommendEvents ?? this.recommendEvents,
      recommendPlaces: recommendPlaces ?? this.recommendPlaces,
      accountingTotal: accountingTotal ?? this.accountingTotal,
      todayAccountingTotal: todayAccountingTotal ?? this.todayAccountingTotal,
      accountingCurrency: accountingCurrency ?? this.accountingCurrency,
      pointsTotal: pointsTotal ?? this.pointsTotal,
      todayPointsTotal: todayPointsTotal ?? this.todayPointsTotal,
    );
  }
}
