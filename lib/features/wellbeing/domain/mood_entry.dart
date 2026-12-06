import 'package:flutter/material.dart';

/// Represents a single mood, gratitude & energy journal entry.
class MoodEntry {
  MoodEntry({
    required this.id,
    required this.date,
    required this.mood, // 1-5 scale (1=very low, 5=very high)
    required this.energy, // 1-5 scale
    required this.gratitudeList, // List of things grateful for
    this.promptTitle,
    this.promptResponse,
    this.prayerQuality, // 1-5 scale
    this.focusQuality, // 1-5 scale
    this.notes,
  });

  final String id;
  final DateTime date;
  final int mood;
  final int energy;
  final List<String> gratitudeList;
  final String? promptTitle;
  final String? promptResponse;
  final int? prayerQuality;
  final int? focusQuality;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': _dateOnly(date),
        'mood': mood,
        'energy': energy,
        'gratitudeList': gratitudeList,
        'promptTitle': promptTitle,
        'promptResponse': promptResponse,
        'prayerQuality': prayerQuality,
        'focusQuality': focusQuality,
        'notes': notes,
      };

  factory MoodEntry.fromJson(Map<String, dynamic> json) => MoodEntry(
        id: json['id'] as String,
        date: _parseDate(json['date']),
        mood: json['mood'] as int,
        energy: json['energy'] as int,
        gratitudeList: (json['gratitudeList'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            [],
        promptTitle: json['promptTitle'] as String?,
        promptResponse: json['promptResponse'] as String?,
        prayerQuality: json['prayerQuality'] as int?,
        focusQuality: json['focusQuality'] as int?,
        notes: json['notes'] as String?,
      );

  MoodEntry copyWith({
    String? id,
    DateTime? date,
    int? mood,
    int? energy,
    List<String>? gratitudeList,
    String? promptTitle,
    String? promptResponse,
    int? prayerQuality,
    int? focusQuality,
    String? notes,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      mood: mood ?? this.mood,
      energy: energy ?? this.energy,
      gratitudeList: gratitudeList ?? this.gratitudeList,
      promptTitle: promptTitle ?? this.promptTitle,
      promptResponse: promptResponse ?? this.promptResponse,
      prayerQuality: prayerQuality ?? this.prayerQuality,
      focusQuality: focusQuality ?? this.focusQuality,
      notes: notes ?? this.notes,
    );
  }

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime _parseDate(Object? value) {
    if (value is! String) throw const FormatException('Invalid journal date.');
    return DateTime.parse(value);
  }
}

/// Daily journal prompts for guided reflection.
enum JournalPrompt {
  gratitude(
      'What are 3 things you\'re grateful for today?', Icons.favorite_outline),
  achievement('What did you accomplish today?', Icons.emoji_events_outlined),
  challenge('What was challenging? How did you handle it?',
      Icons.psychology_outlined),
  intention(
      'What is your intention for tomorrow?', Icons.arrow_forward_outlined),
  reflection(
      'How did you grow spiritually today?', Icons.auto_awesome_outlined),
  connection('Who did you connect with meaningfully?', Icons.people_outline);

  const JournalPrompt(this.text, this.icon);
  final String text;
  final IconData icon;
}

/// Mood emoji representations.
enum MoodLevel {
  veryLow(1, '😞', 'Very Low'),
  low(2, '😔', 'Low'),
  neutral(3, '😐', 'Neutral'),
  high(4, '😊', 'High'),
  veryHigh(5, '😄', 'Very High');

  const MoodLevel(this.value, this.emoji, this.label);
  final int value;
  final String emoji;
  final String label;
}
