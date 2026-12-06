import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/backup/app_backup_service.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';

void main() {
  late AppBackupService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = AppBackupService();
  });

  test('backup includes app-owned values and dynamic data keys', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.moodEntries, '[{"mood":4}]');
    await preferences.setString(
        '${StorageKeys.prayerDayPrefix}2026-12-07', '11100');
    const habitKey = '${StorageKeys.habitCompletedDatesPrefix}morning'
        '${StorageKeys.habitCompletedDatesSuffix}';
    await preferences.setStringList(habitKey, ['2026-12-07']);
    await preferences.setString('unrelated_plugin_value', 'not app data');

    final backup = jsonDecode(
      await service.createBackupJson(
        exportedAt: DateTime.utc(2026, 12, 7),
      ),
    ) as Map<String, dynamic>;
    final values = backup['data'] as Map<String, dynamic>;

    expect(backup['schemaVersion'], 1);
    expect(values[StorageKeys.moodEntries], '[{"mood":4}]');
    expect(values['${StorageKeys.prayerDayPrefix}2026-12-07'], '11100');
    expect(values[habitKey], ['2026-12-07']);
    expect(values, isNot(contains('unrelated_plugin_value')));
  });

  test('replace restore removes stale app keys and restores typed values',
      () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.quranLogs, 'old');
    await preferences.setString(
        '${StorageKeys.prayerDayPrefix}2020-01-01', '11111');
    const oldHabitKey = '${StorageKeys.habitCompletedDatesPrefix}old'
        '${StorageKeys.habitCompletedDatesSuffix}';
    await preferences.setStringList(oldHabitKey, ['2020-01-01']);

    const habitKey = '${StorageKeys.habitCompletedDatesPrefix}morning'
        '${StorageKeys.habitCompletedDatesSuffix}';
    final backup = _backup({
      StorageKeys.moodEntries: '[]',
      StorageKeys.dailyGoalMinutes: 45,
      StorageKeys.favoriteDuas: ['morning', 'evening'],
      '${StorageKeys.prayerDayPrefix}2026-12-07': '10101',
      habitKey: ['2026-12-07'],
    });

    final result = await service.importBackupJson(backup);

    expect(result.importedKeyCount, 5);
    expect(preferences.getString(StorageKeys.moodEntries), '[]');
    expect(preferences.getInt(StorageKeys.dailyGoalMinutes), 45);
    expect(preferences.getStringList(StorageKeys.favoriteDuas), [
      'morning',
      'evening',
    ]);
    expect(
      preferences.getString('${StorageKeys.prayerDayPrefix}2026-12-07'),
      '10101',
    );
    expect(preferences.getStringList(habitKey), ['2026-12-07']);
    expect(preferences.containsKey(oldHabitKey), isFalse);
    expect(preferences.containsKey(StorageKeys.quranLogs), isFalse);
    expect(
      preferences.containsKey('${StorageKeys.prayerDayPrefix}2020-01-01'),
      isFalse,
    );
  });

  test('merge restore retains local values absent from the backup', () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.quranLogs, 'local');
    await preferences.setString(StorageKeys.moodEntries, 'older');

    await service.importBackupJson(
      _backup({StorageKeys.moodEntries: 'newer'}),
      replaceExisting: false,
    );

    expect(preferences.getString(StorageKeys.quranLogs), 'local');
    expect(preferences.getString(StorageKeys.moodEntries), 'newer');
  });

  test('invalid or unknown backup data is rejected without modifying storage',
      () async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(StorageKeys.moodEntries, 'keep');

    expect(
      () => service.previewBackupJson('{broken'),
      throwsA(isA<AppBackupException>()),
    );
    expect(
      () => service.importBackupJson(
        _backup({'arbitrary_key': 'value'}),
      ),
      throwsA(isA<AppBackupException>()),
    );
    expect(preferences.getString(StorageKeys.moodEntries), 'keep');
  });

  test('backup rejects unsupported list types and oversized input', () async {
    expect(
      () => service.importBackupJson(
        _backup({
          StorageKeys.moodEntries: [1, 2, 3]
        }),
      ),
      throwsA(isA<AppBackupException>()),
    );
    expect(
      () => service.importBackupJson(
        _backup({StorageKeys.dailyGoalMinutes: '45'}),
      ),
      throwsA(isA<AppBackupException>()),
    );
    expect(
      () => service.previewBackupJson('x' * (10 * 1024 * 1024 + 1)),
      throwsA(isA<AppBackupException>()),
    );
  });
}

String _backup(Map<String, Object?> values) => jsonEncode({
      'format': 'wellbeing_and_islamic_app_backup',
      'schemaVersion': 1,
      'exportedAt': '2026-12-07T00:00:00.000Z',
      'data': values,
    });
