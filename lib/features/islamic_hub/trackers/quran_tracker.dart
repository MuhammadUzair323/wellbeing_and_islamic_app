import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import 'package:wellbeing_and_islamic_app/core/streak_tracker.dart';
import '../domain/quran_log.dart';
import '../domain/quran_reading_plan.dart';

class QuranTracker extends ChangeNotifier {
  QuranTracker() : _streakTracker = StreakTracker(habitId: 'quran_reading');

  final StreakTracker _streakTracker;
  List<QuranLog> _logs = [];
  List<QuranReadingPlan> _readingPlans = [];
  int _dailyTargetPages = 0;
  bool _initialized = false;
  String? _loadError;

  bool get isInitialized => _initialized;
  String? get loadError => _loadError;
  List<QuranLog> get logs => List.unmodifiable(_logs);
  List<QuranReadingPlan> get readingPlans => List.unmodifiable(_readingPlans);
  List<QuranReadingPlan> get activeReadingPlans => List.unmodifiable(
        _readingPlans
            .where((plan) => plan.status == QuranReadingPlanStatus.active),
      );
  int get dailyTargetPages => _dailyTargetPages;
  int get currentStreak => _streakTracker.currentStreak;
  bool get isInWarning => _streakTracker.isInWarning;

  int get pagesReadToday => getPagesReadForDate(DateTime.now());
  int get totalPagesLogged =>
      _logs.fold(0, (total, log) => total + log.pagesRead);
  int get reflectionsCount =>
      _logs.where((log) => log.reflection?.trim().isNotEmpty == true).length;
  int? get highestPageRead {
    final pageMarkers =
        _logs.map((log) => log.lastPageRead).whereType<int>().toList();
    return pageMarkers.isEmpty
        ? null
        : pageMarkers.reduce((a, b) => a > b ? a : b);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedLogs = prefs.get(StorageKeys.quranLogs);
      if (storedLogs != null && storedLogs is! String) {
        throw const FormatException('Quran logs must be stored as text.');
      }
      final jsonString = storedLogs as String?;
      if (jsonString != null) {
        try {
          final decoded = jsonDecode(jsonString);
          if (decoded is! List) {
            throw const FormatException('Quran logs must be stored as a list.');
          }
          final validLogs = <QuranLog>[];
          final seenIds = <String>{};
          var skippedRows = 0;
          for (final value in decoded) {
            try {
              if (value is! Map<String, dynamic>) {
                throw const FormatException('A Quran log must be an object.');
              }
              final log = QuranLog.fromJson(value);
              _validateLog(log);
              if (!seenIds.add(log.id)) {
                throw const FormatException('Duplicate Quran log ID.');
              }
              validLogs.add(log);
            } on FormatException catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Quran log: $error');
            } on TypeError catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Quran log: $error');
            } on ArgumentError catch (error) {
              skippedRows++;
              debugPrint('Skipping invalid Quran log: $error');
            }
          }
          _logs = validLogs..sort((a, b) => b.date.compareTo(a.date));
          if (skippedRows > 0) {
            _loadError =
                '$skippedRows invalid reading ${skippedRows == 1 ? 'entry was' : 'entries were'} skipped.';
          }
        } on FormatException catch (error) {
          _loadError = 'Saved reading history could not be decoded.';
          debugPrint('Unable to decode Quran logs: $error');
        } on TypeError catch (error) {
          _loadError = 'Saved reading history has an invalid format.';
          debugPrint('Unable to decode Quran logs: $error');
        }
      }
      final storedTarget = prefs.get(StorageKeys.quranDailyTarget);
      _dailyTargetPages =
          storedTarget is int && storedTarget >= 0 && storedTarget <= 604
              ? storedTarget
              : 0;
      _loadReadingPlans(prefs.get(StorageKeys.quranReadingPlans));
      await _streakTracker.load();
    } catch (error) {
      _loadError ??= 'Reading history could not be loaded. Please try again.';
      debugPrint('Unable to initialize Quran tracker: $error');
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> setDailyTarget(int pages) async {
    if (pages < 0 || pages > 604) {
      throw ArgumentError.value(
        pages,
        'pages',
        'Daily target must be between 0 and 604 pages.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(StorageKeys.quranDailyTarget, pages);
    _dailyTargetPages = pages;
    notifyListeners();
  }

  Future<void> addReadingPlan(QuranReadingPlan plan) async {
    if (_readingPlans.any((existing) => existing.id == plan.id)) {
      throw ArgumentError.value(
        plan.id,
        'plan.id',
        'Reading plan IDs must be unique.',
      );
    }
    final updated = [..._readingPlans, plan]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _saveReadingPlans(updated);
    _readingPlans = updated;
    notifyListeners();
  }

  Future<void> updateReadingPlan(QuranReadingPlan plan) async {
    final index = _planIndex(plan.id);
    final updated = [..._readingPlans]..[index] = plan;
    updated.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    await _saveReadingPlans(updated);
    _readingPlans = updated;
    notifyListeners();
  }

  Future<void> setReadingPlanPaused(
    String id, {
    required bool paused,
  }) async {
    final index = _planIndex(id);
    final current = _readingPlans[index];
    final updatedPlan = paused ? current.pause() : current.resume();
    if (identical(updatedPlan, current)) return;
    final updated = [..._readingPlans]..[index] = updatedPlan;
    await _saveReadingPlans(updated);
    _readingPlans = updated;
    notifyListeners();
  }

  Future<void> recordReadingPlanProgress(
    String id,
    int throughPage, {
    DateTime? recordedAt,
  }) async {
    final index = _planIndex(id);
    final updatedPlan = _readingPlans[index].recordThroughPage(
      throughPage,
      recordedAt: recordedAt,
    );
    final updated = [..._readingPlans]..[index] = updatedPlan;
    await _saveReadingPlans(updated);
    _readingPlans = updated;
    notifyListeners();
  }

  Future<void> deleteReadingPlan(String id) async {
    final updated = _readingPlans.where((plan) => plan.id != id).toList();
    if (updated.length == _readingPlans.length) return;
    await _saveReadingPlans(updated);
    _readingPlans = updated;
    notifyListeners();
  }

  Future<void> addLog(QuranLog log) async {
    final normalized =
        log.id.trim().isEmpty ? log.copyWith(id: _newLogId()) : log;
    _validateLog(normalized);
    if (_logs.any((existing) => existing.id == normalized.id)) {
      throw ArgumentError.value(
        normalized.id,
        'log.id',
        'Quran log IDs must be unique.',
      );
    }
    final updated = [..._logs, normalized]
      ..sort((a, b) => b.date.compareTo(a.date));
    await _save(updated);
    _logs = updated;
    await _refreshStreakFor(_dateOnly(normalized.date));
    notifyListeners();
  }

  Future<void> updateLog(QuranLog log) async {
    _validateLog(log);
    final index = _logs.indexWhere((existing) => existing.id == log.id);
    if (index == -1) return;
    final previousDate = _dateOnly(_logs[index].date);
    final updated = [..._logs]..[index] = log;
    updated.sort((a, b) => b.date.compareTo(a.date));
    await _save(updated);
    _logs = updated;
    await _refreshStreakFor(previousDate);
    if (!_sameDay(previousDate, log.date)) {
      await _refreshStreakFor(_dateOnly(log.date));
    }
    notifyListeners();
  }

  Future<void> deleteLog(String id) async {
    final index = _logs.indexWhere((log) => log.id == id);
    if (index == -1) return;
    final date = _dateOnly(_logs[index].date);
    final updated = _logs.where((log) => log.id != id).toList();
    await _save(updated);
    _logs = updated;
    await _refreshStreakFor(date);
    notifyListeners();
  }

  int getPagesReadForDate(DateTime date) {
    return _logs
        .where((log) => _sameDay(log.date, date))
        .fold(0, (total, log) => total + log.pagesRead);
  }

  int getPagesReadBetween(DateTime start, DateTime endExclusive) {
    if (endExclusive.isBefore(start)) {
      throw ArgumentError('The end date must not be before the start date.');
    }
    return _logs
        .where((log) =>
            !log.date.isBefore(start) && log.date.isBefore(endExclusive))
        .fold(0, (total, log) => total + log.pagesRead);
  }

  List<QuranLog> getReflections({DateTime? start, DateTime? endExclusive}) {
    return List.unmodifiable(_logs.where((log) {
      final hasReflection = log.reflection?.trim().isNotEmpty == true;
      return hasReflection &&
          (start == null || !log.date.isBefore(start)) &&
          (endExclusive == null || log.date.isBefore(endExclusive));
    }));
  }

  List<QuranLog> getLogsForDate(DateTime date) {
    return List.unmodifiable(_logs.where((log) => _sameDay(log.date, date)));
  }

  Map<DateTime, int> getWeeklyPagesRead() {
    final now = DateTime.now();
    return {
      for (var offset = 0; offset < 7; offset++)
        DateTime(now.year, now.month, now.day - offset): getPagesReadForDate(
            DateTime(now.year, now.month, now.day - offset)),
    };
  }

  void _validateLog(QuranLog log) {
    if (log.id.trim().isEmpty) {
      throw ArgumentError.value(
          log.id, 'log.id', 'Quran log ID cannot be empty.');
    }
    if (log.pagesRead < 1 || log.pagesRead > 604) {
      throw ArgumentError.value(
        log.pagesRead,
        'log.pagesRead',
        'Pages read must be between 1 and 604.',
      );
    }
    if ((log.note?.length ?? 0) > 300) {
      throw ArgumentError.value(
        log.note,
        'log.note',
        'Notes cannot exceed 300 characters.',
      );
    }
    if ((log.surahName?.length ?? 0) > 80) {
      throw ArgumentError.value(
        log.surahName,
        'log.surahName',
        'Surah name cannot exceed 80 characters.',
      );
    }
    if (log.juzNumber != null && (log.juzNumber! < 1 || log.juzNumber! > 30)) {
      throw ArgumentError.value(
        log.juzNumber,
        'log.juzNumber',
        'Juz number must be between 1 and 30.',
      );
    }
    if (log.lastPageRead != null &&
        (log.lastPageRead! < 1 || log.lastPageRead! > 604)) {
      throw ArgumentError.value(
        log.lastPageRead,
        'log.lastPageRead',
        'Last page read must be between 1 and 604.',
      );
    }
    if ((log.reflection?.length ?? 0) > 1200) {
      throw ArgumentError.value(
        log.reflection,
        'log.reflection',
        'Reflections cannot exceed 1,200 characters.',
      );
    }
  }

  Future<void> _refreshStreakFor(DateTime date) async {
    await _streakTracker.setCompleted(date, getPagesReadForDate(date) > 0);
  }

  Future<void> _save(List<QuranLog> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(logs.map((log) => log.toJson()).toList());
    await prefs.setString(StorageKeys.quranLogs, jsonString);
  }

  Future<void> _saveReadingPlans(List<QuranReadingPlan> plans) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      StorageKeys.quranReadingPlans,
      jsonEncode(plans.map((plan) => plan.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Reading plans could not be saved.');
    }
  }

  void _loadReadingPlans(Object? storedPlans) {
    if (storedPlans == null) return;
    if (storedPlans is! String) {
      _reportLoadError('Saved reading plans have an invalid storage type.');
      return;
    }

    Object? decoded;
    try {
      decoded = jsonDecode(storedPlans);
    } on FormatException catch (error) {
      debugPrint('Unable to decode Quran reading plans: $error');
      _reportLoadError('Saved reading plans could not be decoded.');
      return;
    }
    if (decoded is! List) {
      _reportLoadError('Saved reading plans have an invalid format.');
      return;
    }

    final plans = <QuranReadingPlan>[];
    final seenIds = <String>{};
    var skipped = 0;
    for (final value in decoded) {
      try {
        if (value is! Map<String, dynamic>) {
          throw const FormatException('A reading plan must be an object.');
        }
        final plan = QuranReadingPlan.fromJson(value);
        if (!seenIds.add(plan.id)) {
          throw const FormatException('Duplicate reading plan ID.');
        }
        plans.add(plan);
      } on FormatException catch (error) {
        skipped++;
        debugPrint('Skipping invalid Quran reading plan: $error');
      } on TypeError catch (error) {
        skipped++;
        debugPrint('Skipping invalid Quran reading plan: $error');
      } on ArgumentError catch (error) {
        skipped++;
        debugPrint('Skipping invalid Quran reading plan: $error');
      }
    }
    _readingPlans = plans..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    if (skipped > 0) {
      _reportLoadError(
        '$skipped invalid Quran ${skipped == 1 ? 'plan was' : 'plans were'} skipped.',
      );
    }
  }

  int _planIndex(String id) {
    final index = _readingPlans.indexWhere((plan) => plan.id == id);
    if (index == -1) {
      throw StateError('Quran reading plan "$id" was not found.');
    }
    return index;
  }

  void _reportLoadError(String message) {
    _loadError = _loadError == null ? message : '$_loadError $message';
  }

  String _newLogId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    var candidate = timestamp.toString();
    var suffix = 0;
    while (_logs.any((log) => log.id == candidate)) {
      candidate = '${timestamp}_${suffix++}';
    }
    return candidate;
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
