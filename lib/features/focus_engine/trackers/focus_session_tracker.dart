import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/focus_session.dart';
import '../domain/focus_analytics.dart';
import '../../../core/streak_tracker.dart';
import '../../../core/constants/storage_keys.dart';

/// State manager for focus sessions using SharedPreferences.
class FocusSessionTracker extends ChangeNotifier {
  FocusSessionTracker()
      : _streakTracker = StreakTracker(habitId: 'focus_sessions');

  final StreakTracker _streakTracker;

  List<FocusSession> _sessions = [];
  int _dailyGoal = 0; // 0 means no goal set
  bool _isInitialized = false;

  List<FocusSession> get sessions => List.unmodifiable(_sessions);
  bool get isInitialized => _isInitialized;
  int get dailyGoal => _dailyGoal;

  FocusPeriodStats get overallAnalytics => FocusAnalytics.summary(_sessions);

  List<FocusTrendBucket> getWeeklyTrend({DateTime? now}) =>
      FocusAnalytics.weeklyTrend(_sessions, now: now);

  List<FocusTrendBucket> getMonthlyTrend({
    DateTime? now,
    int monthCount = 6,
  }) =>
      FocusAnalytics.monthlyTrend(
        _sessions,
        now: now,
        monthCount: monthCount,
      );

  FocusPeriodStats getAnalyticsForDateRange(DateTime start, DateTime end) {
    final localStart = start.toLocal();
    final localEnd = end.toLocal();
    if (!localEnd.isAfter(localStart)) {
      throw ArgumentError('The end of the range must be after its start.');
    }
    return FocusPeriodStats.fromSessions(_sessions.where((session) {
      final localDate = session.startTime.toLocal();
      return !localDate.isBefore(localStart) && localDate.isBefore(localEnd);
    }));
  }

  int get completedFocusMinutesToday => getTotalMinutesForDate(DateTime.now());

  double get dailyGoalProgress {
    if (_dailyGoal == 0) return 0;
    return (completedFocusMinutesToday / _dailyGoal).clamp(0.0, 1.0);
  }

  /// Current focus streak: consecutive days with at least one focus session.
  int get currentStreak => _streakTracker.currentStreak;

  /// Whether the streak is in warning state (yesterday had session, today doesn't).
  bool get isInWarning => _streakTracker.isInWarning;

  /// Initialize the tracker and load saved sessions.
  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(StorageKeys.focusSessions);
    if (jsonString != null) {
      try {
        final decoded = jsonDecode(jsonString);
        if (decoded is List) {
          _sessions = decoded
              .whereType<Map<String, dynamic>>()
              .map(_tryParseSession)
              .whereType<FocusSession>()
              .toList()
            ..sort((a, b) => b.startTime.compareTo(a.startTime));
        }
      } catch (_) {
        _sessions = [];
      }
    }
    _dailyGoal = prefs.getInt(StorageKeys.dailyGoalMinutes) ?? 0;
    await _streakTracker.load();
    _isInitialized = true;
    notifyListeners();
  }

  /// Add a new completed session.
  Future<void> addSession(FocusSession session) async {
    _validateSession(session);
    if (_sessions.any((existing) => existing.id == session.id)) {
      throw ArgumentError.value(
        session.id,
        'session.id',
        'Session IDs must be unique.',
      );
    }
    final updated = [..._sessions, session]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    await _save(updated);
    _sessions = updated;
    await _refreshStreakFor(_dateOnly(session.startTime));
    notifyListeners();
  }

  /// Update an existing session.
  Future<void> updateSession(FocusSession session) async {
    _validateSession(session);
    final index = _sessions.indexWhere((s) => s.id == session.id);
    if (index != -1) {
      final previousDate = _dateOnly(_sessions[index].startTime);
      final updated = [..._sessions]..[index] = session;
      updated.sort((a, b) => b.startTime.compareTo(a.startTime));
      await _save(updated);
      _sessions = updated;
      await _refreshStreakFor(previousDate);
      if (!_sameDay(previousDate, session.startTime)) {
        await _refreshStreakFor(_dateOnly(session.startTime));
      }
      notifyListeners();
    }
  }

  /// Delete a session.
  Future<void> deleteSession(String id) async {
    final index = _sessions.indexWhere((session) => session.id == id);
    if (index == -1) return;
    final existing = _sessions[index];
    final updated = _sessions.where((session) => session.id != id).toList();
    await _save(updated);
    _sessions = updated;
    await _refreshStreakFor(_dateOnly(existing.startTime));
    notifyListeners();
  }

  /// Clear all session history.
  Future<void> clearAll() async {
    await _save([]);
    _sessions = [];
    await _streakTracker.reset();
    notifyListeners();
  }

  /// Set the daily focus goal in minutes.
  Future<void> setDailyGoal(int minutes) async {
    if (minutes < 0 || minutes > 1440) {
      throw ArgumentError.value(
        minutes,
        'minutes',
        'Daily goal must be between 0 and 1,440 minutes.',
      );
    }
    _dailyGoal = minutes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(StorageKeys.dailyGoalMinutes, minutes);
    notifyListeners();
  }

  /// Get sessions filtered by category.
  List<FocusSession> getSessionsByCategory(FocusCategory category) {
    return _sessions.where((s) => s.category == category).toList();
  }

  /// Get sessions filtered by session type.
  List<FocusSession> getSessionsByType(SessionType type) {
    return _sessions.where((s) => s.sessionType == type).toList();
  }

  /// Get total focus minutes for a specific date.
  int getTotalMinutesForDate(DateTime date) {
    final localDate = date.toLocal();
    return _sessions
        .where((s) =>
            s.startTime.toLocal().year == localDate.year &&
            s.startTime.toLocal().month == localDate.month &&
            s.startTime.toLocal().day == localDate.day &&
            s.sessionType == SessionType.focus &&
            s.isCompleted)
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  /// Get weekly stats for the last 7 days.
  Map<DateTime, int> getWeeklyStats() {
    final now = DateTime.now();
    final stats = <DateTime, int>{};
    for (int i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      stats[date] = getTotalMinutesForDate(date);
    }
    return stats;
  }

  /// Get category breakdown for a date range.
  Map<FocusCategory, int> getCategoryBreakdown(
      {DateTime? start, DateTime? end}) {
    final filtered = _sessions.where((s) {
      if (start != null && s.startTime.isBefore(start)) return false;
      if (end != null && s.startTime.isAfter(end)) return false;
      return s.sessionType == SessionType.focus && s.isCompleted;
    });
    final breakdown = <FocusCategory, int>{};
    for (final category in FocusCategory.values) {
      breakdown[category] = filtered
          .where((s) => s.category == category)
          .fold(0, (sum, s) => sum + s.durationMinutes);
    }
    return breakdown;
  }

  /// Get total interruptions for a date.
  int getInterruptionsForDate(DateTime date) {
    final localDate = date.toLocal();
    return _sessions
        .where((s) =>
            s.startTime.toLocal().year == localDate.year &&
            s.startTime.toLocal().month == localDate.month &&
            s.startTime.toLocal().day == localDate.day)
        .fold(0, (sum, s) => sum + s.interruptionCount);
  }

  Future<void> _save(List<FocusSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await prefs.setString(StorageKeys.focusSessions, jsonString);
  }

  FocusSession? _tryParseSession(Map<String, dynamic> json) {
    try {
      final session = FocusSession.fromJson(json);
      _validateSession(session);
      return session;
    } catch (_) {
      return null;
    }
  }

  void _validateSession(FocusSession session) {
    if (session.id.trim().isEmpty) {
      throw ArgumentError.value(
        session.id,
        'session.id',
        'Session ID cannot be empty.',
      );
    }
    if (session.durationMinutes <= 0) {
      throw ArgumentError.value(
        session.durationMinutes,
        'session.durationMinutes',
        'Session duration must be positive.',
      );
    }
    if (session.interruptionCount < 0) {
      throw ArgumentError.value(
        session.interruptionCount,
        'session.interruptionCount',
        'Interruption count cannot be negative.',
      );
    }
  }

  Future<void> _refreshStreakFor(DateTime date) async {
    final localDate = date.toLocal();
    final hasCompletedFocusSession = _sessions.any(
      (session) =>
          session.sessionType == SessionType.focus &&
          session.isCompleted &&
          _sameDay(session.startTime.toLocal(), localDate),
    );
    await _streakTracker.setCompleted(
        _dateOnly(localDate), hasCompletedFocusSession);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.toLocal().year, date.toLocal().month, date.toLocal().day);

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
