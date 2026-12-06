import 'package:flutter/material.dart';

/// Represents a single screen time check-in / dopamine detox log.
class ScreenTimeLog {
  ScreenTimeLog({
    required this.id,
    required this.date,
    required this.phoneFreeMinutes,
    required this.windDownCompleted,
    required this.dopamineDetoxLevel, // 1-5 scale
    this.screenBreaksCompleted = 0,
    this.completedWindDownItems = const [],
    this.notes,
  });

  final String id;
  final DateTime date;
  final int phoneFreeMinutes;
  final bool windDownCompleted;
  final int dopamineDetoxLevel;
  final int screenBreaksCompleted;
  final List<String> completedWindDownItems;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': _dateOnly(date),
        'phoneFreeMinutes': phoneFreeMinutes,
        'windDownCompleted': windDownCompleted,
        'dopamineDetoxLevel': dopamineDetoxLevel,
        'screenBreaksCompleted': screenBreaksCompleted,
        'completedWindDownItems': completedWindDownItems,
        'notes': notes,
      };

  factory ScreenTimeLog.fromJson(Map<String, dynamic> json) => ScreenTimeLog(
        id: json['id'] as String,
        date: _parseDate(json['date']),
        phoneFreeMinutes: json['phoneFreeMinutes'] as int,
        windDownCompleted: json['windDownCompleted'] as bool,
        dopamineDetoxLevel: json['dopamineDetoxLevel'] as int,
        screenBreaksCompleted: json['screenBreaksCompleted'] as int? ?? 0,
        completedWindDownItems:
            (json['completedWindDownItems'] as List<dynamic>?)
                    ?.map((item) => item as String)
                    .toList() ??
                const [],
        notes: json['notes'] as String?,
      );

  ScreenTimeLog copyWith({
    String? id,
    DateTime? date,
    int? phoneFreeMinutes,
    bool? windDownCompleted,
    int? dopamineDetoxLevel,
    int? screenBreaksCompleted,
    List<String>? completedWindDownItems,
    String? notes,
  }) {
    return ScreenTimeLog(
      id: id ?? this.id,
      date: date ?? this.date,
      phoneFreeMinutes: phoneFreeMinutes ?? this.phoneFreeMinutes,
      windDownCompleted: windDownCompleted ?? this.windDownCompleted,
      dopamineDetoxLevel: dopamineDetoxLevel ?? this.dopamineDetoxLevel,
      screenBreaksCompleted:
          screenBreaksCompleted ?? this.screenBreaksCompleted,
      completedWindDownItems:
          completedWindDownItems ?? this.completedWindDownItems,
      notes: notes ?? this.notes,
    );
  }

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime _parseDate(Object? value) {
    if (value is! String) {
      throw const FormatException('Invalid screen-time date.');
    }
    return DateTime.parse(value);
  }
}

/// Wind-down bedtime checklist items.
enum WindDownItem {
  noScreens30Min('No screens 30 min before bed', Icons.phone_android_outlined),
  dimLights('Dim lights', Icons.light_mode_outlined),
  readBook('Read a book', Icons.menu_book_outlined),
  prayMeditate('Pray / Meditate', Icons.self_improvement_outlined),
  journal('Journal', Icons.edit_note_outlined),
  stretch('Light stretch', Icons.accessibility_new_outlined);

  const WindDownItem(this.label, this.icon);
  final String label;
  final IconData icon;
}
