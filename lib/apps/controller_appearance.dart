import 'package:flutter/material.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A device preference, independent of the signed-in or PIN workspace.
class ControllerAppearance extends SafeChangeNotifier {
  ControllerAppearance._(this._preferences, this._dark);

  static const _darkKey = 'appearance_dark_notebook';
  final SharedPreferences? _preferences;
  bool _dark;
  bool _saving = false;

  ThemeMode get themeMode => _dark ? ThemeMode.dark : ThemeMode.light;
  bool get isDark => _dark;

  static Future<ControllerAppearance> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return ControllerAppearance._(
        preferences,
        preferences.getBool(_darkKey) ?? false,
      );
    } catch (_) {
      return ControllerAppearance._(null, false);
    }
  }

  Future<void> toggle() async {
    if (_saving || notifierDisposed) return;
    _saving = true;
    _dark = !_dark;
    notifyListeners();
    try {
      await _preferences?.setBool(_darkKey, _dark);
    } catch (_) {
      // Keep the selection for this session if device storage is unavailable.
    } finally {
      _saving = false;
    }
  }
}
