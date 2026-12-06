import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/screen_time_log.dart';

/// Tracker for screen time / dopamine detox logs.
class ScreenTimeTracker extends ChangeNotifier {
  List<ScreenTimeLog> _logs = [];
  bool _initialized = false;
  String? _initializationError;
  int _dailyBreakGoal = 4;

  bool get isInitialized => _initialized;
  String? get initializationError => _initializationError;
  int get dailyBreakGoal => _dailyBreakGoal;
  List<ScreenTimeLog> get logs => List.unmodifiable(
        [..._logs]..sort((a, b) => b.date.compareTo(a.date)),
      );

  Future<void> initialize() async {
    if (_initialized) return;
    _initializationError = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedGoal = prefs.getInt(StorageKeys.screenBreakDailyGoal) ?? 4;
      _dailyBreakGoal = savedGoal >= 1 && savedGoal <= 24 ? savedGoal : 4;
      final jsonString = prefs.getString(StorageKeys.screenTimeLogs);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString);
        if (decoded is List) {
          _logs = [];
          for (final row in decoded) {
            if (row is! Map) continue;
            try {
              final log =
                  ScreenTimeLog.fromJson(Map<String, dynamic>.from(row));
              final migratedLog =
                  log.windDownCompleted && log.completedWindDownItems.isEmpty
                      ? log.copyWith(
                          completedWindDownItems: WindDownItem.values
                              .map((item) => item.name)
                              .toList(),
                        )
                      : log;
              _validateLog(migratedLog);
              _logs.add(migratedLog);
            } catch (_) {
              // Preserve valid check-ins if a stored row is damaged.
            }
          }
          _logs.sort((a, b) => b.date.compareTo(a.date));
        }
      }
      _initialized = true;
      notifyListeners();
    } catch (error) {
      _initializationError = 'Could not load screen-time history: $error';
      notifyListeners();
    }
  }

  Future<void> addLog(ScreenTimeLog log) async {
    _validateLog(log);
    if (_logs.any((existing) =>
        existing.id == log.id && !_sameDay(existing.date, log.date))) {
      throw ArgumentError.value(log.id, 'log.id', 'Log IDs must be unique.');
    }
    final index =
        _logs.indexWhere((existing) => _sameDay(existing.date, log.date));
    final updated = [..._logs];
    if (index == -1) {
      updated.add(log);
    } else {
      updated[index] = log;
    }
    await _replaceLogs(updated);
  }

  Future<void> updateLog(ScreenTimeLog log) async {
    _validateLog(log);
    final index = _logs.indexWhere((l) => l.id == log.id);
    if (index != -1) {
      final updated = [..._logs]..[index] = log;
      final duplicateDay = updated.indexWhere(
        (existing) =>
            existing.id != log.id && _sameDay(existing.date, log.date),
      );
      if (duplicateDay != -1) updated.removeAt(duplicateDay);
      if (updated.any(
        (existing) =>
            existing.id == log.id && !_sameDay(existing.date, log.date),
      )) {
        throw ArgumentError.value(log.id, 'log.id', 'Log IDs must be unique.');
      }
      await _replaceLogs(updated);
    }
  }

  Future<void> deleteLog(String id) async {
    final updated = _logs.where((log) => log.id != id).toList();
    if (updated.length == _logs.length) return;
    await _replaceLogs(updated);
  }

  ScreenTimeLog? getTodaysLog() {
    final today = DateTime.now();
    try {
      return _logs.firstWhere((l) =>
          l.date.year == today.year &&
          l.date.month == today.month &&
          l.date.day == today.day);
    } catch (_) {
      return null;
    }
  }

  ScreenTimeLog? getLogForDate(DateTime date) {
    try {
      return _logs.firstWhere((log) => _sameDay(log.date, date));
    } on StateError {
      return null;
    }
  }

  List<ScreenTimeLog> getLogsBetween(DateTime start, DateTime end) {
    final firstDay = DateTime(start.year, start.month, start.day);
    final lastDay = DateTime(end.year, end.month, end.day);
    if (lastDay.isBefore(firstDay)) return const [];
    return logs.where((log) {
      final day = DateTime(log.date.year, log.date.month, log.date.day);
      return !day.isBefore(firstDay) && !day.isAfter(lastDay);
    }).toList(growable: false);
  }

  Future<void> setDailyBreakGoal(int goal) async {
    if (goal < 1 || goal > 24) {
      throw ArgumentError.value(
        goal,
        'goal',
        'Daily screen-break goal must be between 1 and 24.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setInt(StorageKeys.screenBreakDailyGoal, goal)) {
      throw StateError('Screen-break goal could not be saved.');
    }
    _dailyBreakGoal = goal;
    notifyListeners();
  }

  int getCurrentStreak() {
    var streak = 0;
    DateTime cursor = DateTime.now();
    if (!_hasWindDownOn(cursor)) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    while (streak < 3650 && _hasWindDownOn(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Map<DateTime, int> getWeeklyPhoneFreeMinutes() {
    final now = DateTime.now();
    final stats = <DateTime, int>{};
    for (int i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      final log = _logs.firstWhere(
        (l) =>
            l.date.year == date.year &&
            l.date.month == date.month &&
            l.date.day == date.day,
        orElse: () => ScreenTimeLog(
          id: '',
          date: date,
          phoneFreeMinutes: 0,
          windDownCompleted: false,
          dopamineDetoxLevel: 0,
        ),
      );
      stats[date] = log.phoneFreeMinutes;
    }
    return stats;
  }

  Map<DateTime, int> getWeeklyScreenBreaks() {
    final now = DateTime.now();
    final stats = <DateTime, int>{};
    for (var i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      stats[date] = getLogForDate(date)?.screenBreaksCompleted ?? 0;
    }
    return stats;
  }

  bool _hasWindDownOn(DateTime date) => _logs.any(
        (log) => _sameDay(log.date, date) && log.windDownCompleted,
      );

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  void _validateLog(ScreenTimeLog log) {
    if (log.id.trim().isEmpty) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Screen-time log ID cannot be empty.');
    }
    if (log.phoneFreeMinutes < 0 || log.phoneFreeMinutes > 1440) {
      throw ArgumentError.value(
        log.phoneFreeMinutes,
        'log.phoneFreeMinutes',
        'Phone-free minutes must be between 0 and 1440.',
      );
    }
    if (log.dopamineDetoxLevel < 1 || log.dopamineDetoxLevel > 5) {
      throw ArgumentError.value(
        log.dopamineDetoxLevel,
        'log.dopamineDetoxLevel',
        'Detox level must be between 1 and 5.',
      );
    }
    if (log.screenBreaksCompleted < 0 || log.screenBreaksCompleted > 24) {
      throw ArgumentError.value(
        log.screenBreaksCompleted,
        'log.screenBreaksCompleted',
        'Screen breaks must be between 0 and 24.',
      );
    }
    final validWindDownItems = WindDownItem.values.map((item) => item.name);
    if (log.completedWindDownItems.toSet().length !=
            log.completedWindDownItems.length ||
        log.completedWindDownItems
            .any((item) => !validWindDownItems.contains(item))) {
      throw ArgumentError.value(
        log.completedWindDownItems,
        'log.completedWindDownItems',
        'Wind-down checklist contains an invalid or repeated item.',
      );
    }
    if (log.windDownCompleted !=
        (log.completedWindDownItems.length == WindDownItem.values.length)) {
      throw ArgumentError(
        'Wind-down completion must match the checklist state.',
      );
    }
    if ((log.notes?.length ?? 0) > 2000) {
      throw ArgumentError('Screen-time notes cannot exceed 2000 characters.');
    }
  }

  Future<void> _replaceLogs(List<ScreenTimeLog> logs) async {
    logs.sort((a, b) => b.date.compareTo(a.date));
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(logs.map((l) => l.toJson()).toList());
    if (!await prefs.setString(StorageKeys.screenTimeLogs, jsonString)) {
      throw StateError('Screen-time changes could not be saved.');
    }
    _logs = logs;
    notifyListeners();
  }
}
