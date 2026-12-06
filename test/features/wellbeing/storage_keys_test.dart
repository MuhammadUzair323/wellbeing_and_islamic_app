import 'package:flutter_test/flutter_test.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';

void main() {
  test('backup key list covers all static feature data without duplicates', () {
    expect(
      StorageKeys.exportableKeys.length,
      StorageKeys.exportableKeys.toSet().length,
    );
    expect(
      StorageKeys.exportableKeys,
      containsAll([
        StorageKeys.focusSessions,
        StorageKeys.dailyGoalMinutes,
        StorageKeys.focusStreak,
        StorageKeys.prayerLastActiveDay,
        StorageKeys.prayerStreak,
        StorageKeys.customDuas,
        StorageKeys.fastingLogs,
        StorageKeys.charityLogs,
        StorageKeys.appSettings,
        StorageKeys.isIslamicEdition,
        StorageKeys.favoriteDuas,
        StorageKeys.quranLogs,
        StorageKeys.quranDailyTarget,
        StorageKeys.dhikrSessions,
        StorageKeys.dhikrLastSession,
        StorageKeys.screenTimeLogs,
        StorageKeys.screenBreakDailyGoal,
        StorageKeys.moodEntries,
        StorageKeys.routines,
        StorageKeys.habitLogs,
      ]),
    );
    expect(
      StorageKeys.exportableKeys,
      isNot(contains(StorageKeys.prayerDayPrefix)),
    );
    expect(StorageKeys.habitCompletedDatesPrefix, isNotEmpty);
    expect(StorageKeys.habitCompletedDatesSuffix, isNotEmpty);
    const habitStreakKey = '${StorageKeys.habitCompletedDatesPrefix}'
        'reading${StorageKeys.habitCompletedDatesSuffix}';
    const prayerDayKey = '${StorageKeys.prayerDayPrefix}2026-03-05';
    expect(StorageKeys.isExportableDynamicKey(habitStreakKey), isTrue);
    expect(StorageKeys.isExportableDynamicKey(prayerDayKey), isTrue);
    expect(
      StorageKeys.isExportableDynamicKey(StorageKeys.prayerDayPrefix),
      isFalse,
    );
    expect(
      StorageKeys.isExportableDynamicKey(
        '${StorageKeys.prayerDayPrefix}2026-02-31',
      ),
      isFalse,
    );
    expect(
      StorageKeys.isExportableDynamicKey(
        '${StorageKeys.habitCompletedDatesPrefix}'
        '${StorageKeys.habitCompletedDatesSuffix}',
      ),
      isFalse,
    );
    expect(
      StorageKeys.isExportableDynamicKey(StorageKeys.screenTimeLogs),
      isFalse,
    );
  });
}
