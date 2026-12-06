import 'package:flutter/material.dart';

/// Represents a single habit in a routine.
class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
    this.targetCount = 1,
    this.unit = 'times',
    this.isMorning = true,
    this.order = 0,
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
  });

  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final int targetCount;
  final String unit;
  final bool isMorning;
  final int order;
  final List<int> weekdays;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'icon': icon.codePoint,
        'color': color.toARGB32(),
        'targetCount': targetCount,
        'unit': unit,
        'isMorning': isMorning,
        'order': order,
        'weekdays': weekdays,
      };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'] as String,
        title: json['title'] as String,
        icon: _iconFromCodePoint(json['icon'] as int),
        color: Color(json['color'] as int),
        targetCount: json['targetCount'] as int? ?? 1,
        unit: json['unit'] as String? ?? 'times',
        isMorning: json['isMorning'] as bool? ?? true,
        order: json['order'] as int? ?? 0,
        weekdays: (json['weekdays'] as List<dynamic>?)
                ?.map((day) => day as int)
                .toList() ??
            const [1, 2, 3, 4, 5, 6, 7],
      );

  static const List<IconData> _persistedIcons = [
    Icons.brightness_3_outlined,
    Icons.menu_book_outlined,
    Icons.auto_awesome_outlined,
    Icons.fitness_center_outlined,
    Icons.breakfast_dining_outlined,
    Icons.event_note_outlined,
    Icons.brightness_5_outlined,
    Icons.nights_stay_outlined,
    Icons.psychology_outlined,
    Icons.favorite_outline,
    Icons.bedtime_outlined,
    Icons.nightlight_outlined,
    Icons.check_circle_outline,
  ];

  static IconData _iconFromCodePoint(int codePoint) {
    return _persistedIcons.firstWhere(
      (icon) => icon.codePoint == codePoint,
      orElse: () => Icons.check_circle_outline,
    );
  }

  Habit copyWith({
    String? id,
    String? title,
    IconData? icon,
    Color? color,
    int? targetCount,
    String? unit,
    bool? isMorning,
    int? order,
    List<int>? weekdays,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      targetCount: targetCount ?? this.targetCount,
      unit: unit ?? this.unit,
      isMorning: isMorning ?? this.isMorning,
      order: order ?? this.order,
      weekdays: weekdays ?? this.weekdays,
    );
  }
}

/// Represents a daily routine (morning or evening).
class Routine {
  Routine({
    required this.id,
    required this.name,
    required this.habits,
    this.isActive = true,
  });

  final String id;
  final String name;
  final List<Habit> habits;
  final bool isActive;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'habits': habits.map((h) => h.toJson()).toList(),
        'isActive': isActive,
      };

  factory Routine.fromJson(Map<String, dynamic> json) => Routine(
        id: json['id'] as String,
        name: json['name'] as String,
        habits: (json['habits'] as List<dynamic>?)
                ?.map((e) => Habit.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        isActive: json['isActive'] as bool? ?? true,
      );

  Routine copyWith({
    String? id,
    String? name,
    List<Habit>? habits,
    bool? isActive,
  }) {
    return Routine(
      id: id ?? this.id,
      name: name ?? this.name,
      habits: habits ?? this.habits,
      isActive: isActive ?? this.isActive,
    );
  }
}

/// Represents a habit completion log for a specific date.
class HabitLog {
  HabitLog({
    required this.id,
    required this.habitId,
    required this.date,
    required this.count,
    this.notes,
  });

  final String id;
  final String habitId;
  final DateTime date;
  final int count;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'habitId': habitId,
        'date': _dateOnly(date),
        'count': count,
        'notes': notes,
      };

  factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
        id: json['id'] as String,
        habitId: json['habitId'] as String,
        date: _parseDate(json['date']),
        count: json['count'] as int,
        notes: json['notes'] as String?,
      );

  HabitLog copyWith({
    String? id,
    String? habitId,
    DateTime? date,
    int? count,
    String? notes,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      count: count ?? this.count,
      notes: notes ?? this.notes,
    );
  }

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime _parseDate(Object? value) {
    if (value is! String) throw const FormatException('Invalid habit date.');
    return DateTime.parse(value);
  }
}

/// Predefined habit templates for quick setup.
class HabitTemplates {
  static const List<Habit> morningTemplates = [
    Habit(
        id: 'fajr',
        title: 'Fajr Prayer',
        icon: Icons.brightness_3_outlined,
        color: Color(0xFF3B82F6),
        isMorning: true,
        order: 0),
    Habit(
        id: 'quran',
        title: 'Quran Reading',
        icon: Icons.menu_book_outlined,
        color: Color(0xFF10B981),
        isMorning: true,
        order: 1),
    Habit(
        id: 'dhikr',
        title: 'Morning Adhkar',
        icon: Icons.auto_awesome_outlined,
        color: Color(0xFF8B5CF6),
        isMorning: true,
        order: 2),
    Habit(
        id: 'exercise',
        title: 'Exercise',
        icon: Icons.fitness_center_outlined,
        color: Color(0xFFF59E0B),
        isMorning: true,
        order: 3),
    Habit(
        id: 'breakfast',
        title: 'Healthy Breakfast',
        icon: Icons.breakfast_dining_outlined,
        color: Color(0xFFEC4899),
        isMorning: true,
        order: 4),
    Habit(
        id: 'plan',
        title: 'Plan Day',
        icon: Icons.event_note_outlined,
        color: Color(0xFF06B6D4),
        isMorning: true,
        order: 5),
  ];

  static const List<Habit> eveningTemplates = [
    Habit(
        id: 'maghrib',
        title: 'Maghrib Prayer',
        icon: Icons.brightness_5_outlined,
        color: Color(0xFFF59E0B),
        isMorning: false,
        order: 0),
    Habit(
        id: 'isha',
        title: 'Isha Prayer',
        icon: Icons.nights_stay_outlined,
        color: Color(0xFF3B82F6),
        isMorning: false,
        order: 1),
    Habit(
        id: 'reflection',
        title: 'Daily Reflection',
        icon: Icons.psychology_outlined,
        color: Color(0xFF8B5CF6),
        isMorning: false,
        order: 2),
    Habit(
        id: 'gratitude',
        title: 'Gratitude Journal',
        icon: Icons.favorite_outline,
        color: Color(0xFFEC4899),
        isMorning: false,
        order: 3),
    Habit(
        id: 'wind_down',
        title: 'Wind Down (no screens)',
        icon: Icons.bedtime_outlined,
        color: Color(0xFF10B981),
        isMorning: false,
        order: 4),
    Habit(
        id: 'sleep_early',
        title: 'Sleep by 10 PM',
        icon: Icons.nightlight_outlined,
        color: Color(0xFF6B7280),
        isMorning: false,
        order: 5),
  ];
}
