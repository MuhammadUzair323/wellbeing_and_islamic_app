import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/app_config.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';

enum AppThemePreference { system, light, dark }

class AppSettingsTracker extends ChangeNotifier {
  AppThemePreference _themePreference = AppThemePreference.dark;
  bool _isInitialized = false;
  bool _isIslamicEdition = AppConfig.defaultIslamicEdition;

  AppThemePreference get themePreference => _themePreference;
  bool get isInitialized => _isInitialized;
  bool get isIslamicEdition => _isIslamicEdition;
  ThemeMode get themeMode => switch (_themePreference) {
        AppThemePreference.system => ThemeMode.system,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
      };

  Future<void> initialize() async {
    if (_isInitialized) return;
    final preferences = await SharedPreferences.getInstance();
    final savedTheme = preferences.get(StorageKeys.appSettings);
    if (savedTheme is String) {
      try {
        final decoded = jsonDecode(savedTheme);
        if (decoded is Map<String, dynamic>) {
          final storedValue = decoded['theme'];
          _themePreference = AppThemePreference.values.firstWhere(
            (value) => value.name == storedValue,
            orElse: () => AppThemePreference.dark,
          );
        }
      } on FormatException {
        _themePreference = AppThemePreference.dark;
      }
    }
    final savedEdition = preferences.get(StorageKeys.isIslamicEdition);
    if (savedEdition is bool) _isIslamicEdition = savedEdition;
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> setThemePreference(AppThemePreference preference) async {
    if (preference == _themePreference) return;
    final previous = _themePreference;
    _themePreference = preference;
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        StorageKeys.appSettings,
        jsonEncode({'theme': preference.name}),
      );
      if (!saved) throw StateError('The theme preference was not saved.');
    } catch (_) {
      _themePreference = previous;
      rethrow;
    }
    notifyListeners();
  }

  Future<void> setIslamicEdition(bool enabled) async {
    if (enabled == _isIslamicEdition) return;
    final previous = _isIslamicEdition;
    _isIslamicEdition = enabled;
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(
        StorageKeys.isIslamicEdition,
        enabled,
      );
      if (!saved) throw StateError('The edition preference was not saved.');
    } catch (_) {
      _isIslamicEdition = previous;
      rethrow;
    }
    notifyListeners();
  }
}
