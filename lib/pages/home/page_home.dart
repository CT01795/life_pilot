import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/online_dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_record_navigation.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/recommend_event_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/recommend_place_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/online_today_schedule_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:provider/provider.dart';

class PageHome extends StatefulWidget {
  const PageHome({super.key});

  @override
  State<PageHome> createState() => _PageHomeState();
}

class _PageHomeState extends State<PageHome> {
  final _scheduleKey = GlobalKey();
  final _recommendEventsKey = GlobalKey();
  final _recommendPlacesKey = GlobalKey();
  final _accountingKey = GlobalKey();
  final _pointsKey = GlobalKey();
  bool _todayScheduleExpanded = false;
  bool _recommendEventsExpanded = false;
  bool _recommendPlacesExpanded = false;
  String? _coreAccount;
  Future<void>? _recommendEventsLoad;
  Future<void>? _recommendPlacesLoad;
  int? _recommendEventsScope;
  int? _recommendPlacesScope;
  int? _visibleScope;
  bool? _coreIncludedPoints;
  late final CalendarDayRollover _dayRollover;

  @override
  void initState() {
    super.initState();
    _dayRollover = CalendarDayRollover(_refreshDateSections);
  }

  void _refreshDateSections() {
    final account = context.read<ModelAuthView>().account;
    if (account == null || account.isEmpty) return;
    unawaited(
      context.read<ControllerDashboard>().refreshForDayChange(
        account: account,
        includePoints: context.read<ControllerPageMain>().canAccess(
          PageType.pointsRecord,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dayRollover.dispose();
    super.dispose();
  }

  Future<void> _loadCore(String account, {required bool includePoints}) async {
    final operation = context.read<ControllerDashboard>().refreshCore(
      account: account,
      includePoints: includePoints,
    );
    _coreAccount = account;
    _coreIncludedPoints = includePoints;
    await operation;
  }

  Future<void> _newHomeSchedule() async {
    final main = context.read<ControllerPageMain>();
    final calendar = context.read<ControllerCalendar?>();
    final account = context.read<ModelAuthView>().account;
    if (calendar == null ||
        account == null ||
        main.auth.isAnonymous ||
        !main.canAccess(PageType.personalEvent)) {
      return;
    }
    final current = calendar.captureCalendarMemoryScope();
    final dashboard = context.read<ControllerDashboard>();
    final homeScope = dashboard.scopeRevision;
    await runWithSourceRouteScope(
      context,
      (
        changes: Listenable.merge([calendar, main, main.auth, dashboard]),
        isCurrent: () =>
            mounted &&
            current() &&
            dashboard.scopeRevision == homeScope &&
            main.canAccess(PageType.personalEvent),
      ),
      (scope) => openEventEditor(
        context,
        scope: scope,
        builder: (_) => PageCalendarAdd(
          controllerCalendar: calendar,
          initialDate: DateTime.now(),
        ),
        onSaved: (_) => dashboard.retrySection(
          section: DashboardSection.todaySchedule,
          account: account,
        ),
      ),
    );
  }

  void _openSection(
    GlobalKey key,
    VoidCallback expand, {
    Future<void> Function()? load,
  }) {
    setState(expand);
    if (load != null) unawaited(load());
    revealDashboardSection(key, isCurrent: () => mounted);
  }

  Future<void> _ensureRecommendEvents({
    bool forceRefresh = false,
    bool readCities = true,
  }) async {
    final account = context.read<ModelAuthView>().account;
    if (account == null || account.isEmpty) return;
    final dashboard = context.read<ControllerDashboard>();
    final scope = dashboard.scopeRevision;
    await dashboard.waitForSettings(account: account);
    if (!mounted ||
        dashboard.scopeRevision != scope ||
        context.read<ModelAuthView>().account != account) {
      return;
    }
    if (_recommendEventsScope != scope) {
      _recommendEventsScope = scope;
      _recommendEventsLoad = null;
    }
    if (_recommendEventsLoad != null && !forceRefresh) {
      return _recommendEventsLoad;
    }
    final operation = Future.wait<void>([
      if (readCities)
        dashboard.loadRecommendationCities(account, forceRefresh: forceRefresh),
      dashboard.retrySection(
        section: DashboardSection.recommendEvents,
        account: account,
      ),
    ]);
    _recommendEventsLoad = operation;
    if (mounted) setState(() {});
    await operation;
  }

  Future<void> _ensureRecommendPlaces({
    bool forceRefresh = false,
    bool readCities = true,
  }) async {
    final account = context.read<ModelAuthView>().account;
    if (account == null || account.isEmpty) return;
    final dashboard = context.read<ControllerDashboard>();
    final scope = dashboard.scopeRevision;
    await dashboard.waitForSettings(account: account);
    if (!mounted ||
        dashboard.scopeRevision != scope ||
        context.read<ModelAuthView>().account != account) {
      return;
    }
    if (_recommendPlacesScope != scope) {
      _recommendPlacesScope = scope;
      _recommendPlacesLoad = null;
    }
    if (_recommendPlacesLoad != null && !forceRefresh) {
      return _recommendPlacesLoad;
    }
    final operation = Future.wait<void>([
      if (readCities)
        dashboard.loadRecommendationCities(account, forceRefresh: forceRefresh),
      dashboard.retrySection(
        section: DashboardSection.recommendPlaces,
        account: account,
      ),
    ]);
    _recommendPlacesLoad = operation;
    if (mounted) setState(() {});
    await operation;
  }

  @override
  Widget build(BuildContext context) {
    final (accountingExpanded, pointsExpanded) = context
        .select<ControllerDashboard, (bool, bool)>(
          (controller) => (
            controller.isLedgerExpanded(points: false),
            controller.isLedgerExpanded(points: true),
          ),
        );
    void setLedgerExpanded(bool points, bool expanded) => context
        .read<ControllerDashboard>()
        .setLedgerExpanded(points: points, expanded: expanded);
    void revealLedger(GlobalKey key, bool points) {
      setLedgerExpanded(points, true);
      revealDashboardSection(key, isCurrent: () => mounted);
    }

    final pointsEnabled = context.select<ControllerPageMain, bool>(
      (controller) => controller.canAccess(PageType.pointsRecord),
    );
    final account = context.watch<ModelAuthView>().account;
    final scope = context.select<ControllerDashboard, int>(
      (controller) => controller.scopeRevision,
    );
    if (_visibleScope != scope) {
      _visibleScope = scope;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            context.read<ControllerDashboard>().scopeRevision != scope) {
          return;
        }
        if (_recommendEventsExpanded) unawaited(_ensureRecommendEvents());
        if (_recommendPlacesExpanded) unawaited(_ensureRecommendPlaces());
      });
    }
    if (account != null &&
        account.isNotEmpty &&
        (_coreAccount != account || _coreIncludedPoints != pointsEnabled)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            context.read<ModelAuthView>().account == account &&
            (_coreAccount != account || _coreIncludedPoints != pointsEnabled)) {
          unawaited(_loadCore(account, includePoints: pointsEnabled));
        }
      });
    }
    return DashboardBody(
      onRefresh: () async {
        final account = context.read<ModelAuthView>().account;

        if (account == null || account.isEmpty) {
          return;
        }

        final dashboard = context.read<ControllerDashboard>();
        final refreshScope = dashboard.scopeRevision;
        final coreOperation = dashboard.refreshCore(
          account: account,
          includePoints: pointsEnabled,
          refreshShared: true,
        );
        _coreAccount = account;
        await coreOperation;
        if (!mounted || dashboard.scopeRevision != refreshScope) return;
        final refreshEvents =
            _recommendEventsScope == refreshScope &&
            _recommendEventsLoad != null;
        final refreshPlaces =
            _recommendPlacesScope == refreshScope &&
            _recommendPlacesLoad != null;
        await Future.wait<void>([
          if (refreshEvents || refreshPlaces)
            dashboard.loadRecommendationCities(account, forceRefresh: true),
          if (refreshEvents)
            _ensureRecommendEvents(forceRefresh: true, readCities: false),
          if (refreshPlaces)
            _ensureRecommendPlaces(forceRefresh: true, readCities: false),
        ]);
      },
      sections: [
        TodayLifeOverviewCard(
          overview: context.select((ControllerDashboard c) => c.todayOverview),
          scheduleFailed: context.select(
            (ControllerDashboard c) =>
                c.hasFailed(DashboardSection.todaySchedule),
          ),
          onRetrySchedule: () async {
            final account = context.read<ModelAuthView>().account;
            if (account == null) return;
            await context.read<ControllerDashboard>().retrySection(
              section: DashboardSection.todaySchedule,
              account: account,
            );
          },
          onAddSchedule:
              context.select(
                (ControllerPageMain c) =>
                    !c.auth.isAnonymous && c.canAccess(PageType.personalEvent),
              )
              ? _newHomeSchedule
              : null,
          accountingQuickAddEnabled: !context.select<ControllerDashboard, bool>(
            (c) =>
                c.quickEntry.switchingLedger(points: false) ||
                (c.sharedLedger(points: false) == null &&
                    c.ledgerCard(points: false).today == null),
          ),
          pointsQuickAddEnabled: !context.select<ControllerDashboard, bool>(
            (c) =>
                c.quickEntry.switchingLedger(points: true) ||
                (c.sharedLedger(points: true) == null &&
                    c.ledgerCard(points: true).today == null),
          ),
          showPoints: pointsEnabled,
          onSchedulePressed: () =>
              _openSection(_scheduleKey, () => _todayScheduleExpanded = true),
          onAccountingPressed: () => revealLedger(_accountingKey, false),
          onPointsPressed: () => revealLedger(_pointsKey, true),
          onAccountingQuickAdd: () =>
              unawaited(openHomeAccountingQuickAdd(context)),
          onPointsQuickAdd: () => unawaited(openHomePointQuickAdd(context)),
          onDiscoverEvents: () => _openSection(
            _recommendEventsKey,
            () => _recommendEventsExpanded = true,
            load: _ensureRecommendEvents,
          ),
          onDiscoverPlaces: () => _openSection(
            _recommendPlacesKey,
            () => _recommendPlacesExpanded = true,
            load: _ensureRecommendPlaces,
          ),
        ),
        OnlineTodayScheduleCard(
          key: _scheduleKey,
          showPoints: pointsEnabled,
          isExpanded: _todayScheduleExpanded,
          onExpansionChanged: (value) =>
              setState(() => _todayScheduleExpanded = value),
        ),
        OnlineDashboardLedgerCard(
          points: false,
          key: _accountingKey,
          isExpanded: accountingExpanded,
          onExpansionChanged: (value) => setLedgerExpanded(false, value),
        ),
        if (pointsEnabled)
          OnlineDashboardLedgerCard(
            points: true,
            key: _pointsKey,
            isExpanded: pointsExpanded,
            onExpansionChanged: (value) => setLedgerExpanded(true, value),
          ),
        RecommendEventCard(
          key: _recommendEventsKey,
          isExpanded: _recommendEventsExpanded,
          hasRequestedData:
              _recommendEventsScope == scope && _recommendEventsLoad != null,
          onExpansionChanged: (value) {
            setState(() => _recommendEventsExpanded = value);
            if (value) unawaited(_ensureRecommendEvents());
          },
        ),
        RecommendPlaceCard(
          key: _recommendPlacesKey,
          isExpanded: _recommendPlacesExpanded,
          hasRequestedData:
              _recommendPlacesScope == scope && _recommendPlacesLoad != null,
          onExpansionChanged: (value) {
            setState(() => _recommendPlacesExpanded = value);
            if (value) unawaited(_ensureRecommendPlaces());
          },
        ),
      ],
    );
  }
}
