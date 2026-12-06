import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/routine_habit.dart';

/// Tracker for daily routines and habits.
class RoutineTracker extends ChangeNotifier {
  List<Routine> _routines = [];
  List<HabitLog> _logs = [];
  bool _initialized = false;
  String? _initializationError;

  bool get isInitialized => _initialized;
  String? get initializationError => _initializationError;
  List<Routine> get routines => List.unmodifiable(_routines);
  List<HabitLog> get logs => List.unmodifiable(
        [..._logs]..sort((a, b) => b.date.compareTo(a.date)),
      );

  Future<void> initialize() async {
    if (_initialized) return;
    _initializationError = null;
    try {
      final prefs = await SharedPreferences.getInstance();

      final routinesJson = prefs.getString(StorageKeys.routines);
      if (routinesJson != null) {
        _routines = _decodeRows(
          routinesJson,
          (row) {
            final routine = Routine.fromJson(row);
            _validateRoutine(routine);
            return routine;
          },
        );
      }

      final logsJson = prefs.getString(StorageKeys.habitLogs);
      if (logsJson != null) {
        _logs = _decodeRows(logsJson, (row) {
          final log = HabitLog.fromJson(row);
          _validateHabitLog(log);
          return log;
        })
          ..sort((a, b) => b.date.compareTo(a.date));
      }

      if (routinesJson == null) {
        _routines = [
          Routine(
            id: 'morning',
            name: 'Morning Routine',
            habits: HabitTemplates.morningTemplates,
          ),
          Routine(
            id: 'evening',
            name: 'Evening Routine',
            habits: HabitTemplates.eveningTemplates,
          ),
        ];
        await _saveRoutines();
      }

      _initialized = true;
      notifyListeners();
    } catch (error) {
      _initializationError = 'Could not load routines: $error';
      notifyListeners();
    }
  }

  Future<void> addRoutine(Routine routine) async {
    _validateRoutine(routine);
    if (_routines.any((existing) => existing.id == routine.id)) {
      throw ArgumentError.value(
        routine.id,
        'routine.id',
        'Routine IDs must be unique.',
      );
    }
    _ensureHabitIdsAvailable(routine);
    final updated = [..._routines, routine];
    await _writeRoutines(updated);
    _routines = updated;
    notifyListeners();
  }

  Future<void> updateRoutine(Routine routine) async {
    _validateRoutine(routine);
    final index = _routines.indexWhere((r) => r.id == routine.id);
    if (index != -1) {
      _ensureHabitIdsAvailable(routine, exceptRoutineId: routine.id);
      final updated = [..._routines]..[index] = routine;
      await _writeRoutines(updated);
      _routines = updated;
      notifyListeners();
    }
  }

  Future<void> deleteRoutine(String id) async {
    final updated = _routines.where((routine) => routine.id != id).toList();
    if (updated.length == _routines.length) return;
    await _writeRoutines(updated);
    _routines = updated;
    notifyListeners();
  }

  Future<void> deleteHabit(String routineId, String habitId) async {
    final index = _routines.indexWhere((routine) => routine.id == routineId);
    if (index == -1) return;
    final routine = _routines[index];
    final updated = routine.copyWith(
      habits: routine.habits.where((habit) => habit.id != habitId).toList(),
    );
    final routines = [..._routines]..[index] = updated;
    await _writeRoutines(routines);
    _routines = routines;
    notifyListeners();
  }

  Future<void> logHabit(HabitLog log) async {
    _validateHabitLog(log);
    if (_logs.any((existing) =>
        existing.id == log.id &&
        (existing.habitId != log.habitId ||
            !_sameDay(existing.date, log.date)))) {
      throw ArgumentError.value(log.id, 'log.id', 'Log IDs must be unique.');
    }
    // Check if already logged for this date/habit
    final updated = [..._logs];
    final existingIndex = updated.indexWhere(
      (existing) =>
          existing.habitId == log.habitId && _sameDay(existing.date, log.date),
    );
    if (existingIndex == -1) {
      updated.add(log);
    } else {
      updated[existingIndex] = log;
    }
    await _writeLogs(updated);
    _logs = updated;
    notifyListeners();
  }

  Future<void> deleteHabitLog(String id) async {
    final updated = _logs.where((log) => log.id != id).toList();
    if (updated.length == _logs.length) return;
    await _writeLogs(updated);
    _logs = updated;
    notifyListeners();
  }

  Map<String, int> getTodaysProgress() {
    return getProgressForDate(DateTime.now());
  }

  Map<String, int> getProgressForDate(DateTime date) {
    final progress = <String, int>{};
    for (final routine in _routines) {
      for (final habit in routine.habits) {
        progress[habit.id] = getLogForDate(habit.id, date)?.count ?? 0;
      }
    }
    return progress;
  }

  int getTodaysCompletedCount() {
    return getCompletedCountForDate(DateTime.now());
  }

  int getCompletedCountForDate(DateTime date) {
    final progress = getProgressForDate(date);
    return _scheduledHabitsFor(date)
        .where((habit) => (progress[habit.id] ?? 0) >= habit.targetCount)
        .length;
  }

  int getScheduledHabitCountForDate(DateTime date) =>
      _scheduledHabitsFor(date).length;

  HabitLog? getLogForDate(String habitId, DateTime date) {
    for (final log in _logs) {
      if (log.habitId == habitId && _sameDay(log.date, date)) return log;
    }
    return null;
  }

  List<Habit> _scheduledHabitsFor(DateTime date) => [
        for (final routine in _routines)
          if (routine.isActive)
            for (final habit in routine.habits)
              if (habit.weekdays.contains(date.weekday)) habit,
      ];

  bool isHabitScheduledOn(String habitId, DateTime date) {
    for (final routine in _routines) {
      if (routine.isActive &&
          routine.habits.any((habit) =>
              habit.id == habitId && habit.weekdays.contains(date.weekday))) {
        return true;
      }
    }
    return false;
  }

  Map<DateTime, int> getWeeklyCompletionRate() {
    final now = DateTime.now();
    final stats = <DateTime, int>{};
    for (int i = 0; i < 7; i++) {
      final date =
          DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      stats[date] = getCompletedCountForDate(date);
    }
    return stats;
  }

  int getHabitStreak(String habitId) {
    var streak = 0;
    var cursor = DateTime.now();
    if (!isHabitScheduledOn(habitId, cursor) ||
        !_hasPositiveLog(habitId, cursor)) {
      cursor = _previousScheduledDay(habitId, cursor);
    }
    while (streak < 3650 && isHabitScheduledOn(habitId, cursor)) {
      if (!_hasPositiveLog(habitId, cursor)) break;
      streak++;
      cursor = _previousScheduledDay(habitId, cursor);
    }
    return streak;
  }

  DateTime _previousScheduledDay(String habitId, DateTime date) {
    var cursor = DateTime(date.year, date.month, date.day - 1);
    for (var days = 0; days < 7; days++) {
      if (isHabitScheduledOn(habitId, cursor)) return cursor;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return cursor;
  }

  bool _hasPositiveLog(String habitId, DateTime date) {
    final log = getLogForDate(habitId, date);
    var target = 1;
    for (final routine in _routines) {
      for (final habit in routine.habits) {
        if (habit.id == habitId) {
          target = habit.targetCount;
          break;
        }
      }
    }
    return (log?.count ?? 0) >= target;
  }

  void _validateRoutine(Routine routine) {
    if (routine.id.trim().isEmpty || routine.name.trim().isEmpty) {
      throw ArgumentError('Routine ID and name cannot be empty.');
    }
    final habitIds = <String>{};
    for (final habit in routine.habits) {
      if (habit.id.trim().isEmpty || habit.title.trim().isEmpty) {
        throw ArgumentError('Habit IDs and titles cannot be empty.');
      }
      if (habit.targetCount <= 0) {
        throw ArgumentError.value(
          habit.targetCount,
          'habit.targetCount',
          'Habit targets must be positive.',
        );
      }
      if (!habitIds.add(habit.id)) {
        throw ArgumentError.value(
          habit.id,
          'routine.habits',
          'Habit IDs must be unique within a routine.',
        );
      }
      if (habit.weekdays.isEmpty ||
          habit.weekdays
              .any((day) => day < DateTime.monday || day > DateTime.sunday) ||
          habit.weekdays.toSet().length != habit.weekdays.length) {
        throw ArgumentError.value(
          habit.weekdays,
          'habit.weekdays',
          'Choose one or more unique weekdays from Monday to Sunday.',
        );
      }
    }
  }

  void _ensureHabitIdsAvailable(
    Routine routine, {
    String? exceptRoutineId,
  }) {
    final otherHabitIds = _routines
        .where((existing) => existing.id != exceptRoutineId)
        .expand((existing) => existing.habits)
        .map((habit) => habit.id)
        .toSet();
    for (final habit in routine.habits) {
      if (otherHabitIds.contains(habit.id)) {
        throw ArgumentError.value(
          habit.id,
          'routine.habits',
          'Habit IDs must be unique across routines.',
        );
      }
    }
  }

  void _validateHabitLog(HabitLog log) {
    if (log.id.trim().isEmpty || log.habitId.trim().isEmpty) {
      throw ArgumentError('Habit log and habit IDs cannot be empty.');
    }
    if (log.count < 0 || log.count > 10000) {
      throw ArgumentError.value(
        log.count,
        'log.count',
        'Habit count must be between 0 and 10000.',
      );
    }
    if ((log.notes?.length ?? 0) > 2000) {
      throw ArgumentError('Habit notes cannot exceed 2000 characters.');
    }
  }

  Future<void> _saveRoutines() async {
    await _writeRoutines(_routines);
  }

  Future<void> _writeRoutines(List<Routine> routines) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(routines.map((r) => r.toJson()).toList());
    if (!await prefs.setString(StorageKeys.routines, jsonString)) {
      throw StateError('Routine changes could not be saved.');
    }
  }

  Future<void> _writeLogs(List<HabitLog> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(logs.map((log) => log.toJson()).toList());
    if (!await prefs.setString(StorageKeys.habitLogs, jsonString)) {
      throw StateError('Habit progress could not be saved.');
    }
  }

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  List<T> _decodeRows<T>(
    String source,
    T Function(Map<String, dynamic>) decode,
  ) {
    final decoded = jsonDecode(source);
    if (decoded is! List) return [];
    final result = <T>[];
    for (final value in decoded) {
      if (value is! Map) continue;
      try {
        result.add(decode(Map<String, dynamic>.from(value)));
      } catch (_) {
        // Keep valid records when one persisted row is malformed.
      }
    }
    return result;
  }
}
