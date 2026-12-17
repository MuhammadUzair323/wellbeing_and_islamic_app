/// Constants for SharedPreferences keys to avoid collisions.
class StorageKeys {
  // Focus Engine
  static const String focusSessions = 'focus_sessions';
  static const String dailyGoalMinutes = 'daily_goal_minutes';
  static const String focusStreak = 'focus_sessions_streak';
  static const String habitCompletedDatesPrefix = 'habit_';
  static const String habitCompletedDatesSuffix = '_completed_dates';

  // Islamic Hub
  static const String prayerDayPrefix = 'prayer_day_';
  static const String prayerLastActiveDay = 'prayer_last_active_day';
  static const String prayerStreak = 'prayer_tracker_streak';
  static const String customDuas = 'islamic_custom_duas';

  // Islamic Hub - Fasting & Charity
  static const String fastingLogs = 'islamic_fasting_logs';
  static const String charityLogs = 'islamic_charity_logs';

  // Settings
  static const String appSettings = 'app_settings';
  static const String isIslamicEdition = 'is_islamic_edition';
  static const String favoriteDuas = 'favorite_duas';

  static const String hasSeenOnboarding = 'has_seen_onboarding';

  // Quran Tracker
  static const String quranLogs = 'quran_logs';
  static const String quranDailyTarget = 'quran_daily_target';
  static const String quranReadingPlans = 'quran_reading_plans';

  // Dhikr Tracker
  static const String dhikrSessions = 'dhikr_sessions';
  static const String dhikrLastSession = 'dhikr_last_session';

  // Wellbeing - Screen Time
  static const String screenTimeLogs = 'screen_time_logs';
  static const String screenBreakDailyGoal = 'screen_break_daily_goal';

  // Wellbeing - Mood
  static const String moodEntries = 'mood_entries';

  // Wellbeing - Routines
  static const String routines = 'routines';
  static const String habitLogs = 'habit_logs';

  /// Static SharedPreferences keys whose values contain restorable user data.
  ///
  /// Dynamic prayer-day keys are intentionally excluded; they are enumerated
  /// separately using [prayerDayPrefix]. Dynamic habit-streak keys are
  /// generated from [habitCompletedDatesPrefix] and
  /// [habitCompletedDatesSuffix].
  static const List<String> exportableKeys = [
    focusSessions,
    dailyGoalMinutes,
    focusStreak,
    prayerLastActiveDay,
    prayerStreak,
    customDuas,
    fastingLogs,
    charityLogs,
    appSettings,
    isIslamicEdition,
    favoriteDuas,
    quranLogs,
    quranDailyTarget,
    quranReadingPlans,
    dhikrSessions,
    dhikrLastSession,
    screenTimeLogs,
    screenBreakDailyGoal,
    moodEntries,
    routines,
    habitLogs,
  ];

  /// Whether a discovered SharedPreferences key belongs to dynamic history.
  ///
  /// Backup code should include matching keys alongside [exportableKeys].
  /// Dynamic prayer-day entries and per-habit streak dates cannot be listed
  /// statically because their suffixes depend on the date or habit ID.
  static bool isExportableDynamicKey(String key) {
    return isPrayerDayKey(key) || isHabitStreakKey(key);
  }

  static bool isPrayerDayKey(String key) {
    if (!key.startsWith(prayerDayPrefix)) return false;
    final dateKey = key.substring(prayerDayPrefix.length);
    final date = DateTime.tryParse(dateKey);
    if (date == null) return false;
    final normalized = '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    return dateKey == normalized;
  }

  static bool isHabitStreakKey(String key) {
    if (!key.startsWith(habitCompletedDatesPrefix) ||
        !key.endsWith(habitCompletedDatesSuffix)) {
      return false;
    }
    final idLength = key.length -
        habitCompletedDatesPrefix.length -
        habitCompletedDatesSuffix.length;
    return idLength > 0 && idLength <= 120;
  }
}
