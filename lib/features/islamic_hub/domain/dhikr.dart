/// Data model for a Dhikr session.
class DhikrSession {
  DhikrSession({
    required this.id,
    required this.name,
    required this.count,
    required this.goal,
    required this.updatedAt,
    Map<String, int> dailyCounts = const {},
  }) : dailyCounts = Map.unmodifiable(dailyCounts);

  final String id;
  final String name;
  final int count;
  final int goal;
  final DateTime updatedAt;
  final Map<String, int> dailyCounts;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'count': count,
        'goal': goal,
        'updatedAt': updatedAt.toIso8601String(),
        'dailyCounts': dailyCounts,
      };

  factory DhikrSession.fromJson(Map<String, dynamic> json) {
    final updatedAt = DateTime.parse(json['updatedAt'] as String);
    final count = json['count'] as int;
    final rawDailyCounts = json['dailyCounts'];
    final dailyCounts = rawDailyCounts is Map<String, dynamic>
        ? rawDailyCounts.map((key, value) => MapEntry(key, value as int))
        : count > 0
            ? {_formatDate(updatedAt): count}
            : <String, int>{};
    return DhikrSession(
      id: json['id'] as String,
      name: json['name'] as String,
      count: count,
      goal: json['goal'] as int,
      updatedAt: updatedAt,
      dailyCounts: dailyCounts,
    );
  }

  int countForDate(DateTime date) => dailyCounts[_formatDate(date)] ?? 0;

  DhikrSession copyWith({
    int? count,
    int? goal,
    DateTime? updatedAt,
    Map<String, int>? dailyCounts,
  }) {
    return DhikrSession(
      id: id,
      name: name,
      count: count ?? this.count,
      goal: goal ?? this.goal,
      updatedAt: updatedAt ?? this.updatedAt,
      dailyCounts: dailyCounts ?? this.dailyCounts,
    );
  }
}

String _formatDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
