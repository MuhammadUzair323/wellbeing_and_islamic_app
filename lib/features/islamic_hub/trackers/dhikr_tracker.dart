import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/dhikr.dart';

class DhikrTracker extends ChangeNotifier {
  Map<String, DhikrSession> _sessions = {};
  bool _initialized = false;
  String? _loadError;

  bool get isInitialized => _initialized;
  String? get loadError => _loadError;

  List<DhikrSession> get sessions {
    final sorted = _sessions.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(sorted);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedSessions = prefs.get(StorageKeys.dhikrSessions);
      if (storedSessions == null) {
        _sessions = _starterSessions();
        await _save();
      } else if (storedSessions is! String) {
        _loadError = 'Stored Dhikr counters have an invalid format.';
        _sessions = _starterSessions();
      } else {
        try {
          final decoded = jsonDecode(storedSessions);
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException(
                'Dhikr sessions must be stored as an object.');
          }
          final validSessions = <String, DhikrSession>{};
          var skippedRows = 0;
          for (final entry in decoded.entries) {
            try {
              if (entry.value is! Map<String, dynamic>) {
                throw const FormatException(
                    'A Dhikr session must be an object.');
              }
              final session = DhikrSession.fromJson(
                entry.value as Map<String, dynamic>,
              );
              _validateSession(session);
              if (entry.key != session.id) {
                throw const FormatException(
                    'Dhikr session key does not match its ID.');
              }
              validSessions[entry.key] = session;
            } on FormatException catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Dhikr session: $error');
            } on TypeError catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Dhikr session: $error');
            } on ArgumentError catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Dhikr session: $error');
            }
          }
          _sessions = validSessions;
          if (skippedRows > 0) {
            _loadError =
                '$skippedRows invalid Dhikr ${skippedRows == 1 ? 'counter was' : 'counters were'} skipped.';
          }
        } on FormatException catch (error) {
          _loadError = 'Stored Dhikr counters could not be decoded.';
          debugPrint('Unable to decode Dhikr sessions: $error');
          _sessions = {};
        } on TypeError catch (error) {
          _loadError = 'Stored Dhikr counters have an invalid format.';
          debugPrint('Unable to decode Dhikr sessions: $error');
          _sessions = {};
        } on ArgumentError catch (error) {
          _loadError = 'Stored Dhikr counters contain invalid values.';
          debugPrint('Unable to decode Dhikr sessions: $error');
          _sessions = {};
        }
      }
    } catch (error) {
      _loadError ??= 'Dhikr counters could not be loaded. Please try again.';
      debugPrint('Unable to initialize Dhikr tracker: $error');
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> addSession(DhikrSession session) async {
    _validateSession(session);
    if (_sessions.containsKey(session.id)) {
      throw ArgumentError.value(
        session.id,
        'session.id',
        'Dhikr session IDs must be unique.',
      );
    }
    await _replaceSessions({..._sessions, session.id: session});
  }

  Future<void> updateSession(DhikrSession session) async {
    _validateSession(session);
    if (!_sessions.containsKey(session.id)) return;
    await _replaceSessions({
      ..._sessions,
      session.id: session.copyWith(updatedAt: DateTime.now()),
    });
  }

  Future<void> setGoal(String id, int goal) async {
    if (goal < 1 || goal > 10000) {
      throw ArgumentError.value(
          goal, 'goal', 'Goal must be between 1 and 10000.');
    }
    final session = _sessions[id];
    if (session == null) return;
    await updateSession(session.copyWith(goal: goal));
  }

  Future<void> increment(String id) async {
    final session = _sessions[id];
    if (session == null) return;
    final today = DateTime.now();
    final dateKey = _formatDate(today);
    final dailyCounts = {
      ...session.dailyCounts,
      dateKey: session.countForDate(today) + 1,
    };
    await updateSession(
      session.copyWith(
        count: session.count + 1,
        dailyCounts: dailyCounts,
      ),
    );
  }

  Future<void> reset(String id) async {
    final session = _sessions[id];
    if (session == null || session.count == 0) return;
    await updateSession(session.copyWith(count: 0));
  }

  Future<void> deleteSession(String id) async {
    if (!_sessions.containsKey(id)) return;
    final updated = {..._sessions}..remove(id);
    await _replaceSessions(updated);
  }

  int getCountForDate(DateTime date) => _sessions.values
      .fold(0, (total, session) => total + session.countForDate(date));

  int getGoalsMetForDate(DateTime date) => _sessions.values
      .where((session) => session.countForDate(date) >= session.goal)
      .length;

  Map<DateTime, int> getRecentDailyCounts({
    int days = 7,
    DateTime? throughDate,
  }) {
    if (days < 1 || days > 366) {
      throw ArgumentError.value(
          days, 'days', 'Days must be between 1 and 366.');
    }
    final end = throughDate ?? DateTime.now();
    final today = DateTime(end.year, end.month, end.day);
    return Map.unmodifiable({
      for (var offset = days - 1; offset >= 0; offset--)
        DateTime(today.year, today.month, today.day - offset): getCountForDate(
            DateTime(today.year, today.month, today.day - offset)),
    });
  }

  Map<String, DhikrSession> _starterSessions() {
    final now = DateTime.now();
    return {
      'subhanallah': DhikrSession(
        id: 'subhanallah',
        name: 'SubhanAllah',
        count: 0,
        goal: 33,
        updatedAt: now,
      ),
      'alhamdulillah': DhikrSession(
        id: 'alhamdulillah',
        name: 'Alhamdulillah',
        count: 0,
        goal: 33,
        updatedAt: now,
      ),
      'allahu_akbar': DhikrSession(
        id: 'allahu_akbar',
        name: 'Allahu Akbar',
        count: 0,
        goal: 33,
        updatedAt: now,
      ),
      'astaghfirullah': DhikrSession(
        id: 'astaghfirullah',
        name: 'Astaghfirullah',
        count: 0,
        goal: 100,
        updatedAt: now,
      ),
    };
  }

  void _validateSession(DhikrSession session) {
    if (session.id.trim().isEmpty || session.name.trim().isEmpty) {
      throw ArgumentError('Dhikr session ID and name cannot be empty.');
    }
    if (session.count < 0 || session.goal < 1 || session.goal > 10000) {
      throw ArgumentError('Dhikr count or goal is outside its valid range.');
    }
    if (session.dailyCounts.values.any((count) => count < 0)) {
      throw ArgumentError('Daily Dhikr counts cannot be negative.');
    }
  }

  Future<void> _replaceSessions(Map<String, DhikrSession> sessions) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      sessions.map((key, value) => MapEntry(key, value.toJson())),
    );
    await prefs.setString(StorageKeys.dhikrSessions, encoded);
    _sessions = sessions;
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _sessions.map((key, value) => MapEntry(key, value.toJson())),
    );
    await prefs.setString(StorageKeys.dhikrSessions, encoded);
  }
}

String _formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
