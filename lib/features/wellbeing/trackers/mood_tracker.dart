import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellbeing_and_islamic_app/core/constants/storage_keys.dart';
import '../domain/mood_entry.dart';

/// Tracker for mood, gratitude & energy journal entries.
class MoodTracker extends ChangeNotifier {
  List<MoodEntry> _entries = [];
  bool _initialized = false;
  String? _initializationError;

  bool get isInitialized => _initialized;
  String? get initializationError => _initializationError;
  List<MoodEntry> get entries => List.unmodifiable(
        [..._entries]..sort((a, b) => b.date.compareTo(a.date)),
      );

  Future<void> initialize() async {
    if (_initialized) return;
    _initializationError = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(StorageKeys.moodEntries);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString);
        if (decoded is List) {
          _entries = [];
          for (final row in decoded) {
            if (row is! Map) continue;
            try {
              final entry = MoodEntry.fromJson(Map<String, dynamic>.from(row));
              _validateEntry(entry);
              _entries.add(entry);
            } catch (_) {
              // Skip malformed rows without discarding the rest of the journal.
            }
          }
          _entries.sort((a, b) => b.date.compareTo(a.date));
        }
      }
      _initialized = true;
      notifyListeners();
    } catch (error) {
      _initializationError = 'Could not load journal entries: $error';
      notifyListeners();
    }
  }

  Future<void> addEntry(MoodEntry entry) async {
    _validateEntry(entry);
    if (_entries.any((existing) =>
        existing.id == entry.id && !_sameDay(existing.date, entry.date))) {
      throw ArgumentError.value(
          entry.id, 'entry.id', 'Entry IDs must be unique.');
    }
    final index = _entries.indexWhere((existing) =>
        existing.date.year == entry.date.year &&
        existing.date.month == entry.date.month &&
        existing.date.day == entry.date.day);
    final updated = [..._entries];
    if (index == -1) {
      updated.add(entry);
    } else {
      updated[index] = entry;
    }
    await _replaceEntries(updated);
  }

  Future<void> updateEntry(MoodEntry entry) async {
    _validateEntry(entry);
    final index = _entries.indexWhere((e) => e.id == entry.id);
    if (index != -1) {
      final updated = [..._entries]..[index] = entry;
      if (updated.any(
        (existing) =>
            existing.id == entry.id && !_sameDay(existing.date, entry.date),
      )) {
        throw ArgumentError.value(
          entry.id,
          'entry.id',
          'Entry IDs must be unique.',
        );
      }
      updated.removeWhere(
        (existing) =>
            existing.id != entry.id && _sameDay(existing.date, entry.date),
      );
      await _replaceEntries(updated);
    }
  }

  Future<void> deleteEntry(String id) async {
    final updated = _entries.where((entry) => entry.id != id).toList();
    if (updated.length == _entries.length) return;
    await _replaceEntries(updated);
  }

  MoodEntry? getTodaysEntry() {
    final today = DateTime.now();
    try {
      return _entries.firstWhere((e) =>
          e.date.year == today.year &&
          e.date.month == today.month &&
          e.date.day == today.day);
    } catch (_) {
      return null;
    }
  }

  List<MoodEntry> getEntriesBetween(DateTime start, DateTime end) {
    final firstDay = _dateOnly(start);
    final lastDay = _dateOnly(end);
    if (lastDay.isBefore(firstDay)) return const [];
    return entries.where((entry) {
      final day = _dateOnly(entry.date);
      return !day.isBefore(firstDay) && !day.isAfter(lastDay);
    }).toList(growable: false);
  }

  ({double? mood, double? energy}) getAverageBetween(
    DateTime start,
    DateTime end,
  ) {
    final inRange = getEntriesBetween(start, end);
    if (inRange.isEmpty) return (mood: null, energy: null);
    final moodTotal = inRange.fold<int>(0, (sum, entry) => sum + entry.mood);
    final energyTotal =
        inRange.fold<int>(0, (sum, entry) => sum + entry.energy);
    return (
      mood: moodTotal / inRange.length,
      energy: energyTotal / inRange.length,
    );
  }

  int getCurrentStreak() {
    var streak = 0;
    DateTime cursor = DateTime.now();
    if (!_hasEntryOn(cursor)) {
      cursor = _addDays(cursor, -1);
    }
    while (streak < 3650 && _hasEntryOn(cursor)) {
      streak++;
      cursor = _addDays(cursor, -1);
    }
    return streak;
  }

  bool _hasEntryOn(DateTime date) {
    return _entries.any((entry) =>
        entry.date.year == date.year &&
        entry.date.month == date.month &&
        entry.date.day == date.day);
  }

  Map<DateTime, ({int mood, int energy})> getWeeklyMoodEnergy() {
    final now = DateTime.now();
    final stats = <DateTime, ({int mood, int energy})>{};
    for (int i = 0; i < 7; i++) {
      final date = DateTime(now.year, now.month, now.day - i);
      final entry = _entries.firstWhere(
        (e) =>
            e.date.year == date.year &&
            e.date.month == date.month &&
            e.date.day == date.day,
        orElse: () => MoodEntry(
          id: '',
          date: date,
          mood: 0,
          energy: 0,
          gratitudeList: [],
        ),
      );
      stats[date] = (mood: entry.mood, energy: entry.energy);
    }
    return stats;
  }

  void _validateEntry(MoodEntry entry) {
    if (entry.id.trim().isEmpty) {
      throw ArgumentError.value(
          entry.id, 'entry.id', 'Entry ID cannot be empty.');
    }
    if (entry.mood < 1 || entry.mood > 5) {
      throw ArgumentError.value(
          entry.mood, 'entry.mood', 'Mood must be between 1 and 5.');
    }
    if (entry.energy < 1 || entry.energy > 5) {
      throw ArgumentError.value(
          entry.energy, 'entry.energy', 'Energy must be between 1 and 5.');
    }
    for (final value in [entry.prayerQuality, entry.focusQuality]) {
      if (value != null && (value < 1 || value > 5)) {
        throw ArgumentError.value(
            value, 'quality', 'Quality scores must be between 1 and 5.');
      }
    }
    if (entry.gratitudeList.any((item) => item.trim().isEmpty)) {
      throw ArgumentError.value(
        entry.gratitudeList,
        'entry.gratitudeList',
        'Gratitude entries cannot be blank.',
      );
    }
    if (entry.gratitudeList.length > 10 ||
        entry.gratitudeList.any((item) => item.length > 300)) {
      throw ArgumentError.value(
        entry.gratitudeList,
        'entry.gratitudeList',
        'Add up to 10 gratitude items, each no longer than 300 characters.',
      );
    }
    if ((entry.promptTitle?.length ?? 0) > 200 ||
        (entry.promptResponse?.length ?? 0) > 2000 ||
        (entry.notes?.length ?? 0) > 5000) {
      throw ArgumentError('Journal responses are too long.');
    }
  }

  Future<void> _replaceEntries(List<MoodEntry> entries) async {
    entries.sort((a, b) => b.date.compareTo(a.date));
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(entries.map((e) => e.toJson()).toList());
    if (!await prefs.setString(StorageKeys.moodEntries, jsonString)) {
      throw StateError('Journal changes could not be saved.');
    }
    _entries = entries;
    notifyListeners();
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static DateTime _addDays(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);
}
