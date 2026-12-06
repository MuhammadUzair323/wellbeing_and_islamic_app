import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/streak_tracker.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/prayer.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';

/// State manager for the Daily Prayer (Namaz) Tracker.
///
/// Uses a generic StreakTracker for streak logic while maintaining
/// prayer-specific storage for individual prayer completion states.
class PrayerTracker extends ChangeNotifier {
  PrayerTracker() : _streakTracker = StreakTracker(habitId: 'prayer_tracker');

  final StreakTracker _streakTracker;

  /// Order of the flags inside the persisted day string.
  static const List<Prayer> _orderedPrayers = Prayer.values;

  /// Current completion state for the [activeDate]'s prayers.
  Map<Prayer, bool> _activeDatePrayers = {};

  /// The date whose prayers and streak are currently loaded.
  DateTime? _activeDate;

  bool _initialized = false;
  bool _streakLoaded = false;

  /// Current completion state for the active date's prayers.
  Map<Prayer, bool> get activeDatePrayers =>
      Map<Prayer, bool>.unmodifiable(_activeDatePrayers);

  /// Active streak: consecutive days (ending at activeDate) with all obligatory prayers done.
  int get streak => _streakTracker.currentStreak;

  /// Whether the streak is in warning state (previous day incomplete).
  bool get hasWarning => _streakTracker.isInWarning;

  /// Number of obligatory prayers completed so far on the active date.
  int get completedOnActiveDate => _completedObligatory;

  /// Total number of obligatory prayers tracked per day (5).
  int get totalPrayers => _orderedPrayers.where((p) => p.isObligatory).length;

  /// True when every obligatory prayer for the active date is checked.
  bool get allCompletedOnActiveDate => _completedObligatory == totalPrayers;

  int get _completedObligatory => _activeDatePrayers.entries
      .where((e) => e.key.isObligatory && e.value)
      .length;

  /// Whether [loadForDate] has finished at least once.
  bool get isInitialized => _initialized;
  DateTime? get activeDate => _activeDate;

  /// Loads the state for [date] (auto-resets for that calendar day) and its streak.
  Future<void> loadForDate(DateTime date) async {
    if (!_streakLoaded) {
      await _streakTracker.load();
      _streakLoaded = true;
    }
    final prefs = await SharedPreferences.getInstance();
    final dateKey = _formatDate(date);

    final storedDay = prefs.get('${StorageKeys.prayerDayPrefix}$dateKey');
    _activeDatePrayers = _decodeDay(storedDay is String ? storedDay : null);
    _activeDate = DateTime(date.year, date.month, date.day);

    // Update streak tracker based on whether all obligatory prayers were completed today
    final todayComplete = _activeDatePrayers.entries
        .where((e) => e.key.isObligatory)
        .every((e) => e.value);
    await _streakTracker.setCompleted(date, todayComplete);

    _initialized = true;
    notifyListeners();
  }

  /// Toggles a single prayer for the active date and persists the change.
  Future<void> togglePrayer(Prayer prayer) async {
    if (!_initialized) {
      await loadForDate(DateTime.now());
    }

    final prefs = await SharedPreferences.getInstance();

    _activeDatePrayers[prayer] = !(_activeDatePrayers[prayer] ?? false);

    final activeDate = _activeDate ?? DateTime.now();
    await prefs.setString(
      '${StorageKeys.prayerDayPrefix}${_formatDate(activeDate)}',
      _encodeDay(_activeDatePrayers),
    );
    await prefs.setString(
        StorageKeys.prayerLastActiveDay, _formatDate(DateTime.now()));

    // Update streak tracker based on whether all obligatory prayers are completed today
    final todayComplete = _activeDatePrayers.entries
        .where((e) => e.key.isObligatory)
        .every((e) => e.value);
    await _streakTracker.setCompleted(activeDate, todayComplete);

    notifyListeners();
  }

  /// Returns the number of obligatory prayers marked complete for each day
  /// between [start] and [end], inclusive, without changing the active date.
  Future<Map<DateTime, int>> getObligatoryCompletionsByDate({
    required DateTime start,
    required DateTime end,
  }) async {
    final first = DateTime(start.year, start.month, start.day);
    final last = DateTime(end.year, end.month, end.day);
    if (last.isBefore(first)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
    final dayCount = DateTime.utc(last.year, last.month, last.day)
        .difference(DateTime.utc(first.year, first.month, first.day))
        .inDays;
    if (dayCount > 365) {
      throw ArgumentError('Prayer analytics ranges cannot exceed 366 days.');
    }

    final prefs = await SharedPreferences.getInstance();
    final result = <DateTime, int>{};
    for (var offset = 0; offset <= dayCount; offset++) {
      final date = DateTime(first.year, first.month, first.day + offset);
      final raw =
          prefs.get('${StorageKeys.prayerDayPrefix}${_formatDate(date)}');
      final day = _decodeDay(raw is String ? raw : null);
      result[date] = day.entries
          .where((entry) => entry.key.isObligatory && entry.value)
          .length;
    }
    return Map.unmodifiable(result);
  }

  /// Formats a [DateTime] as yyyy-MM-dd string.
  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  // ---------------------------------------------------------------------------
  // Encoding helpers
  // ---------------------------------------------------------------------------
  // ---------------------------------------------------------------------------

  Map<Prayer, bool> _decodeDay(String? raw) {
    final result = <Prayer, bool>{};
    for (var i = 0; i < _orderedPrayers.length; i++) {
      final flag = (raw != null && raw.length > i) ? raw[i] : '0';
      result[_orderedPrayers[i]] = flag == '1';
    }
    return result;
  }

  String _encodeDay(Map<Prayer, bool> day) {
    final buffer = StringBuffer();
    for (final prayer in _orderedPrayers) {
      buffer.write((day[prayer] ?? false) ? '1' : '0');
    }
    return buffer.toString();
  }
}
