import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Category tags for focus sessions.
enum FocusCategory {
  work('Work', Icons.work_outline, Color(0xFF3B82F6)),
  study('Study', Icons.school_outlined, Color(0xFF8B5CF6)),
  creative('Creative', Icons.palette_outlined, Color(0xFFEC4899)),
  reading('Reading', Icons.menu_book_outlined, Color(0xFF10B981)),
  exercise('Exercise', Icons.fitness_center_outlined, Color(0xFFF59E0B)),
  meditation('Meditation', Icons.self_improvement_outlined, Color(0xFF06B6D4)),
  other('Other', Icons.more_horiz_outlined, Color(0xFF6B7280));

  const FocusCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

/// Session type for tracking focus vs break sessions.
enum SessionType {
  focus('Focus', Icons.center_focus_strong),
  shortBreak('Short Break', Icons.coffee_outlined),
  longBreak('Long Break', Icons.bedtime_outlined),
  distraction('Distraction', Icons.warning_amber_outlined);

  const SessionType(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Represents a single focus session record.
class FocusSession {
  FocusSession({
    required this.id,
    required this.startTime,
    required this.durationMinutes,
    required this.label,
    this.category = FocusCategory.work,
    this.sessionType = SessionType.focus,
    this.isCompleted = true,
    this.interruptionCount = 0,
    this.notes,
    this.completedAt,
  });

  final String id;
  final DateTime startTime;
  final int durationMinutes;
  final String label;
  final FocusCategory category;
  final SessionType sessionType;
  final bool isCompleted;
  final int interruptionCount;
  final String? notes;
  final DateTime? completedAt;

  DateTime get endTime =>
      completedAt ?? startTime.add(Duration(minutes: durationMinutes));

  String get formattedDate => DateFormat('MMM d, yyyy').format(startTime);
  String get formattedTime => DateFormat('h:mm a').format(startTime);
  String get durationLabel => '$durationMinutes min';

  Map<String, dynamic> toJson() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'durationMinutes': durationMinutes,
        'label': label,
        'category': category.name,
        'sessionType': sessionType.name,
        'isCompleted': isCompleted,
        'interruptionCount': interruptionCount,
        'notes': notes,
        'completedAt': completedAt?.toIso8601String(),
      };

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
        id: json['id'] as String,
        startTime: DateTime.parse(json['startTime'] as String),
        durationMinutes: json['durationMinutes'] as int,
        label: json['label'] as String,
        category: FocusCategory.values.firstWhere(
          (c) => c.name == (json['category'] as String? ?? 'work'),
          orElse: () => FocusCategory.work,
        ),
        sessionType: SessionType.values.firstWhere(
          (s) => s.name == (json['sessionType'] as String? ?? 'focus'),
          orElse: () => SessionType.focus,
        ),
        isCompleted: json['isCompleted'] as bool? ?? true,
        interruptionCount: json['interruptionCount'] as int? ?? 0,
        notes: json['notes'] as String?,
        completedAt: json['completedAt'] == null
            ? null
            : DateTime.parse(json['completedAt'] as String),
      );

  FocusSession copyWith({
    String? id,
    DateTime? startTime,
    int? durationMinutes,
    String? label,
    FocusCategory? category,
    SessionType? sessionType,
    bool? isCompleted,
    int? interruptionCount,
    String? notes,
    DateTime? completedAt,
  }) {
    return FocusSession(
      id: id ?? this.id,
      startTime: startTime ?? this.startTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      label: label ?? this.label,
      category: category ?? this.category,
      sessionType: sessionType ?? this.sessionType,
      isCompleted: isCompleted ?? this.isCompleted,
      interruptionCount: interruptionCount ?? this.interruptionCount,
      notes: notes ?? this.notes,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

/// Preset durations for quick selection.
enum FocusPreset {
  pomodoro(25, 'Pomodoro', Icons.timer_outlined, SessionType.focus),
  deepWork(50, 'Deep Work', Icons.work_outline, SessionType.focus),
  reset(15, 'Reset', Icons.refresh_outlined, SessionType.focus),
  shortBreak(5, 'Short Break', Icons.coffee_outlined, SessionType.shortBreak),
  longBreak(15, 'Long Break', Icons.bedtime_outlined, SessionType.longBreak);

  const FocusPreset(this.minutes, this.label, this.icon, this.sessionType);
  final int minutes;
  final String label;
  final IconData icon;
  final SessionType sessionType;
}
