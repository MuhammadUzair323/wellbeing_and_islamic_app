import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/islamic_models.dart';

class CharityTracker extends ChangeNotifier {
  List<CharityLog> _charityLogs = [];
  bool _initialized = false;
  String? _loadError;

  bool get isInitialized => _initialized;
  String? get loadError => _loadError;
  List<CharityLog> get charityLogs => List.unmodifiable(_charityLogs);

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final storedLogs = prefs.get(StorageKeys.charityLogs);
      if (storedLogs != null && storedLogs is! String) {
        _loadError = 'Stored charity history has an invalid format.';
      } else if (storedLogs is String) {
        try {
          final decoded = jsonDecode(storedLogs);
          if (decoded is! List) {
            throw const FormatException(
                'Charity logs must be stored as a list.');
          }
          _charityLogs = _decodeLogs(decoded)
            ..sort((a, b) => b.date.compareTo(a.date));
        } on FormatException catch (error) {
          _loadError = 'Stored charity history could not be decoded.';
          debugPrint('Unable to decode charity logs: $error');
        }
      }
    } catch (error) {
      _loadError ??= 'Charity history could not be loaded. Please try again.';
      debugPrint('Unable to initialize charity tracker: $error');
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> addCharityLog(CharityLog log) async {
    _validateLog(log);
    if (_charityLogs.any((existing) => existing.id == log.id)) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Charity log IDs must be unique.');
    }
    await _replaceLogs([..._charityLogs, log]);
  }

  Future<void> updateCharityLog(CharityLog updatedLog) async {
    _validateLog(updatedLog);
    final index = _charityLogs.indexWhere((log) => log.id == updatedLog.id);
    if (index == -1) return;

    final updated = [..._charityLogs]..[index] = updatedLog;
    await _replaceLogs(updated);
  }

  Future<void> deleteCharityLog(String logId) async {
    final updated = _charityLogs.where((log) => log.id != logId).toList();
    if (updated.length == _charityLogs.length) return;
    await _replaceLogs(updated);
  }

  Map<String, double> getAmountsByCurrency({
    DateTime? start,
    DateTime? end,
    bool sadaqahJariyahOnly = false,
  }) {
    final totals = <String, double>{};
    for (final log in _charityLogs) {
      if (start != null && log.date.isBefore(start)) continue;
      if (end != null && !log.date.isBefore(end)) continue;
      if (sadaqahJariyahOnly && !log.isSadaqahJariyah) continue;
      totals.update(
        log.currency,
        (total) => total + log.amount,
        ifAbsent: () => log.amount,
      );
    }
    return Map.unmodifiable(totals);
  }

  double getTotalAmount({
    String? currency,
    DateTime? start,
    DateTime? end,
  }) {
    return _sumByCurrency(
      getAmountsByCurrency(start: start, end: end),
      currency,
    );
  }

  double getTotalAmountForDate(DateTime date, {String? currency}) {
    final start = DateTime(date.year, date.month, date.day);
    return getTotalAmount(
      currency: currency,
      start: start,
      end: start.add(const Duration(days: 1)),
    );
  }

  int getCharityCountForRange(DateTime start, DateTime endExclusive) {
    if (endExclusive.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
    return _charityLogs
        .where((log) =>
            !log.date.isBefore(start) && log.date.isBefore(endExclusive))
        .length;
  }

  Map<String, double> getAmountsByType({
    required String currency,
    DateTime? start,
    DateTime? endExclusive,
  }) {
    if (start != null && endExclusive != null && endExclusive.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
    final totals = <String, double>{};
    for (final log in _charityLogs) {
      if (log.currency != currency) continue;
      if (start != null && log.date.isBefore(start)) continue;
      if (endExclusive != null && !log.date.isBefore(endExclusive)) continue;
      totals.update(
        log.type,
        (total) => total + log.amount,
        ifAbsent: () => log.amount,
      );
    }
    return Map.unmodifiable(totals);
  }

  double getTotalAmountForMonth(DateTime date, {String? currency}) {
    return getTotalAmount(
      currency: currency,
      start: DateTime(date.year, date.month),
      end: DateTime(date.year, date.month + 1),
    );
  }

  double getSadaqahJariyahTotal({String? currency}) {
    return _sumByCurrency(
      getAmountsByCurrency(sadaqahJariyahOnly: true),
      currency,
    );
  }

  List<String> getUniqueCharityTypes() {
    return List.unmodifiable(
        _charityLogs.map((log) => log.type).toSet().toList()..sort());
  }

  Map<String, double> getAmountByType({required String currency}) {
    final totals = <String, double>{};
    for (final log in _charityLogs.where((log) => log.currency == currency)) {
      totals.update(
        log.type,
        (total) => total + log.amount,
        ifAbsent: () => log.amount,
      );
    }
    return Map.unmodifiable(totals);
  }

  double _sumByCurrency(Map<String, double> totals, String? currency) {
    if (currency != null) return totals[currency] ?? 0;
    if (totals.length > 1) {
      throw StateError(
          'Specify a currency when charity logs use multiple currencies.');
    }
    return totals.values.fold(0, (total, amount) => total + amount);
  }

  List<CharityLog> _decodeLogs(List<dynamic> values) {
    final logs = <CharityLog>[];
    for (final value in values) {
      try {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('A charity log must be a JSON object.');
        }
        final log = CharityLog.fromJson(value);
        _validateLog(log);
        logs.add(log);
      } on FormatException catch (error) {
        debugPrint('Skipping invalid charity log: $error');
      } on TypeError catch (error) {
        debugPrint('Skipping invalid charity log: $error');
      } on ArgumentError catch (error) {
        debugPrint('Skipping invalid charity log: $error');
      }
    }
    return logs;
  }

  void _validateLog(CharityLog log) {
    if (log.id.trim().isEmpty) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Charity log ID cannot be empty.');
    }
    if (log.type.trim().isEmpty) {
      throw ArgumentError.value(
          log.type, 'log.type', 'Charity type cannot be empty.');
    }
    if (!log.amount.isFinite || log.amount <= 0) {
      throw ArgumentError.value(
          log.amount, 'log.amount', 'Amount must be greater than zero.');
    }
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(log.currency)) {
      throw ArgumentError.value(log.currency, 'log.currency',
          'Currency must be a 3-letter uppercase code.');
    }
    if (log.description.length > 500) {
      throw ArgumentError.value(log.description, 'log.description',
          'Description cannot exceed 500 characters.');
    }
  }

  Future<void> _replaceLogs(List<CharityLog> logs) async {
    logs.sort((a, b) => b.date.compareTo(a.date));
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(logs.map((log) => log.toJson()).toList());
    await prefs.setString(StorageKeys.charityLogs, encoded);
    _charityLogs = logs;
    notifyListeners();
  }
}
