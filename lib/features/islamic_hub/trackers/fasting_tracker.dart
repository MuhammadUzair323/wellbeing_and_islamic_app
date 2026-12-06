import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/islamic_models.dart';

class FastingTracker extends ChangeNotifier {
  List<FastingLog> _fastingLogs = [];
  bool _initialized = false;
  String? _loadError;

  bool get isInitialized => _initialized;
  String? get loadError => _loadError;
  List<FastingLog> get fastingLogs => List.unmodifiable(_fastingLogs);

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final storedLogs = prefs.get(StorageKeys.fastingLogs);
      if (storedLogs != null && storedLogs is! String) {
        _loadError = 'Stored fasting history has an invalid format.';
      } else if (storedLogs is String) {
        try {
          final decoded = jsonDecode(storedLogs);
          if (decoded is! List) {
            throw const FormatException(
                'Fasting logs must be stored as a list.');
          }
          _fastingLogs = _decodeLogs(decoded)
            ..sort((a, b) => b.date.compareTo(a.date));
        } on FormatException catch (error) {
          _loadError = 'Stored fasting history could not be decoded.';
          debugPrint('Unable to decode fasting logs: $error');
        }
      }
    } catch (error) {
      _loadError ??= 'Fasting history could not be loaded. Please try again.';
      debugPrint('Unable to initialize fasting tracker: $error');
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> addFastingLog(FastingLog log) async {
    _validateLog(log);
    if (_fastingLogs.any((existing) => existing.id == log.id)) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Fasting log IDs must be unique.');
    }
    await _replaceLogs([..._fastingLogs, log]);
  }

  Future<void> updateFastingLog(FastingLog updatedLog) async {
    _validateLog(updatedLog);
    final index = _fastingLogs.indexWhere((log) => log.id == updatedLog.id);
    if (index == -1) return;

    final updated = [..._fastingLogs]..[index] = updatedLog;
    await _replaceLogs(updated);
  }

  Future<void> deleteFastingLog(String logId) async {
    final updated = _fastingLogs.where((log) => log.id != logId).toList();
    if (updated.length == _fastingLogs.length) return;
    await _replaceLogs(updated);
  }

  int getTotalFastsCompleted() =>
      _fastingLogs.where((log) => log.isCompleted).length;

  int getFastsCountByType(FastingType type) =>
      _fastingLogs.where((log) => log.type == type).length;

  int getCompletedFastsByType(FastingType type) =>
      _fastingLogs.where((log) => log.type == type && log.isCompleted).length;

  List<FastingLog> getFastsForRange(DateTime start, DateTime endExclusive) {
    if (endExclusive.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
    return List.unmodifiable(_fastingLogs.where((log) {
      return !log.date.isBefore(start) && log.date.isBefore(endExclusive);
    }));
  }

  List<FastingLog> getCompletedFastsForRange(
    DateTime start,
    DateTime endExclusive,
  ) {
    return List.unmodifiable(
      getFastsForRange(start, endExclusive).where((log) => log.isCompleted),
    );
  }

  double getCompletionRateForRange(DateTime start, DateTime endExclusive) {
    final logs = getFastsForRange(start, endExclusive);
    if (logs.isEmpty) return 0;
    return logs.where((log) => log.isCompleted).length / logs.length;
  }

  List<FastingLog> getFastsForMonth(DateTime date) {
    final start = DateTime(date.year, date.month);
    final end = DateTime(date.year, date.month + 1);
    return List.unmodifiable(_fastingLogs.where((log) {
      return !log.date.isBefore(start) && log.date.isBefore(end);
    }));
  }

  Map<FastingType, int> getMonthlyBreakdown(DateTime date) {
    return _breakdown(getFastsForMonth(date));
  }

  Map<FastingType, int> getCompletedMonthlyBreakdown(DateTime date) {
    return _breakdown(
      getFastsForMonth(date).where((log) => log.isCompleted),
    );
  }

  Map<FastingType, int> _breakdown(Iterable<FastingLog> logs) {
    final breakdown = {for (final type in FastingType.values) type: 0};
    for (final log in logs) {
      breakdown[log.type] = breakdown[log.type]! + 1;
    }
    return Map.unmodifiable(breakdown);
  }

  List<FastingLog> _decodeLogs(List<dynamic> values) {
    final logs = <FastingLog>[];
    for (final value in values) {
      try {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('A fasting log must be a JSON object.');
        }
        logs.add(FastingLog.fromJson(value));
      } on FormatException catch (error) {
        debugPrint('Skipping invalid fasting log: $error');
      } on TypeError catch (error) {
        debugPrint('Skipping invalid fasting log: $error');
      }
    }
    return logs;
  }

  void _validateLog(FastingLog log) {
    if (log.id.trim().isEmpty) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Fasting log ID cannot be empty.');
    }
    if (log.notes.length > 300) {
      throw ArgumentError.value(
          log.notes, 'log.notes', 'Notes cannot exceed 300 characters.');
    }
  }

  Future<void> _replaceLogs(List<FastingLog> logs) async {
    logs.sort((a, b) => b.date.compareTo(a.date));
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(logs.map((log) => log.toJson()).toList());
    await prefs.setString(StorageKeys.fastingLogs, encoded);
    _fastingLogs = logs;
    notifyListeners();
  }
}
