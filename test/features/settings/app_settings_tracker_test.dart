import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/app_config.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/core/settings/app_settings_tracker.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppConfig.isIslamicEdition = true;
  });

  test('loads persisted appearance and edition preferences', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      StorageKeys.appSettings,
      '{"theme":"light"}',
    );
    await preferences.setBool(StorageKeys.isIslamicEdition, false);

    final tracker = AppSettingsTracker();
    await tracker.initialize();

    expect(tracker.isInitialized, isTrue);
    expect(tracker.themePreference, AppThemePreference.light);
    expect(tracker.themeMode.name, 'light');
    expect(tracker.isIslamicEdition, isFalse);
  });

  test('persists new settings and exposes them to app configuration', () async {
    final tracker = AppSettingsTracker();
    await tracker.initialize();

    await tracker.setThemePreference(AppThemePreference.system);
    await tracker.setIslamicEdition(false);

    final preferences = await SharedPreferences.getInstance();
    expect(tracker.themeMode.name, 'system');
    expect(tracker.isIslamicEdition, isFalse);
    expect(
      preferences.getString(StorageKeys.appSettings),
      '{"theme":"system"}',
    );
    expect(preferences.getBool(StorageKeys.isIslamicEdition), isFalse);
  });

  test('invalid saved appearance falls back to dark without losing edition',
      () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.appSettings, '{invalid');
    await preferences.setBool(StorageKeys.isIslamicEdition, false);

    final tracker = AppSettingsTracker();
    await tracker.initialize();

    expect(tracker.themePreference, AppThemePreference.dark);
    expect(tracker.isIslamicEdition, isFalse);
  });
}
