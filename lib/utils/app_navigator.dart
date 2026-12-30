import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:life_pilot/utils/logger.dart';

final GlobalKey rootRepaintBoundaryKey = GlobalKey(); // 🌟 新增全局 key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class AppNavigator {
  static void returnToRoot() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final navigator = navigatorKey.currentState;
      if (navigator == null) return;
      navigator.popUntil((route) => route.isFirst);
    });
  }

  AppNavigator._(); // 私有構造，避免實例化
  // ---------------- SnackBar ----------------
  static void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 3),
    Color? backgroundColor,
    Color? foregroundColor,
  }) {
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              message,
              style: foregroundColor == null
                  ? null
                  : TextStyle(color: foregroundColor),
            ),
            duration: duration,
            backgroundColor: backgroundColor,
          ),
        );
    });
  }

  // 顯示錯誤訊息
  static void showErrorBar(String error) {
    final context = scaffoldMessengerKey.currentContext;
    final colors = context == null ? null : Theme.of(context).colorScheme;
    showSnackBar(
      '❌ $error',
      backgroundColor: colors?.errorContainer,
      foregroundColor: colors?.onErrorContainer,
    );
  }

  // ---------------- 錯誤攔截 ----------------
  static void initErrorHandling() {
    FlutterError.onError = (FlutterErrorDetails details) {
      logger.e(
        '❌ Flutter Framework Error: ${details.exceptionAsString()}',
        error: details.exception,
        stackTrace: details.stack,
      );
      if (details.exceptionAsString().contains('RenderFlex overflowed')) {
        debugPrint('⚠️ RenderFlex overflow 發生在：${details.library}');
        if (details.stack != null) debugPrintStack(stackTrace: details.stack);
      }

      //showError(error: "FlutterError.onError: ${details.stack.toString()}");
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      logger.e('🚨 Uncaught async error: $error');
      debugPrintStack(stackTrace: stack);
      //showError(error: "PlatformDispatcher.instance.onError: $error");
      return true;
    };
  }
}
