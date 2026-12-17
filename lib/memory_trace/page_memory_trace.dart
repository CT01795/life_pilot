import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/memory_trace/page_memory_base_event.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:provider/provider.dart';

class PageMemoryTrace extends StatefulWidget {
  const PageMemoryTrace({super.key});

  @override
  State<PageMemoryTrace> createState() => _PageMemoryTraceState();
}

class _PageMemoryTraceState extends State<PageMemoryTrace> {
  late final ControllerEvent _controllerEvent;
  ControllerPageMain? _main;
  Object? _browseScope;

  @override
  void initState() {
    super.initState();
    final context = this.context; // ✅ 避免多次 lookup
    _controllerEvent = ControllerEvent(
      auth: context.read<ControllerAuth>(),
      serviceEvent: context.read<ServiceEvent>(),
      serviceWeather: context.read<ServiceWeather>(),
      tableName: TableNames.memoryTrace,
      toTableName: '',
      modelEvent: ModelEvent(),
    );
    _main = context.read<ControllerPageMain?>();
    final browse = _main?.memoryBrowse;
    _browseScope = browse?.scope;
    if (browse?.selection case final selection?) {
      _controllerEvent.restoreMemoryBrowse(selection);
    }
    _controllerEvent.addListener(_rememberBrowse);
  }

  void _rememberBrowse() {
    final main = _main;
    final scope = _browseScope;
    if (main == null || main.notifierDisposed || scope == null) return;
    final current = main.memoryBrowse.scope;
    if (!identical(current, scope)) {
      _browseScope = current;
      return;
    }
    main.rememberMemoryBrowse(scope, _controllerEvent.memoryBrowseSelection);
  }

  @override
  void dispose() {
    _rememberBrowse();
    _controllerEvent.removeListener(_rememberBrowse);
    _controllerEvent.dispose(); // ✅ 確保釋放資源
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<ControllerAuth>();
    // 如果帳戶還沒載入，先顯示 loading
    // ✅ 這裡不會因為語言切換而重建 ControllerEvent
    // ✅ 但 build() 會重跑，因此 loc 會更新、文字立即刷新
    return ChangeNotifierProvider.value(
      value: _controllerEvent,
      child: MemoryGenericEventPage(
        auth: auth,
        controllerEvent: _controllerEvent,
      ),
    );
  }
}
