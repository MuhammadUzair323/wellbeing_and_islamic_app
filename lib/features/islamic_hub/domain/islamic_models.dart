/// Represents a log for a Sunnah fast.
class FastingLog {
  final String id;
  final DateTime date;
  final FastingType type;
  final bool isCompleted;
  final String notes;

  FastingLog({
    required this.id,
    required this.date,
    required this.type,
    required this.isCompleted,
    this.notes = '',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'type': type.name,
      'isCompleted': isCompleted,
      'notes': notes,
    };
  }

  factory FastingLog.fromJson(Map<String, dynamic> json) {
    return FastingLog(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      type: FastingType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => FastingType.other,
      ),
      isCompleted: json['isCompleted'] as bool? ?? false,
      notes: json['notes'] as String? ?? '',
    );
  }

  FastingLog copyWith({
    String? id,
    DateTime? date,
    FastingType? type,
    bool? isCompleted,
    String? notes,
  }) {
    return FastingLog(
      id: id ?? this.id,
      date: date ?? this.date,
      type: type ?? this.type,
      isCompleted: isCompleted ?? this.isCompleted,
      notes: notes ?? this.notes,
    );
  }
}

/// Types of Sunnah fasts.
enum FastingType {
  mondayThursday('Monday & Thursday'),
  sixDaysOfShawwal('6 Days of Shawwal'),
  dayOfArafah('Day of Arafah'),
  ashura('Ashura (10th Muharram)'),
  whiteThursdays('White Thursdays (Ayyam al-Bidh)'),
  other('Other Sunnah');

  const FastingType(this.displayName);
  final String displayName;
}

/// Represents a log for a charity (Sadaqah) entry.
class CharityLog {
  final String id;
  final DateTime date;
  final String type;
  final double amount;
  final String currency;
  final String description;
  final bool isSadaqahJariyah; // For Sadaqah Jariyah (ongoing charity)

  CharityLog({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.currency,
    required this.description,
    this.isSadaqahJariyah = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'type': type,
      'amount': amount,
      'currency': currency,
      'description': description,
      'isSadaqahJariyah': isSadaqahJariyah,
    };
  }

  factory CharityLog.fromJson(Map<String, dynamic> json) {
    return CharityLog(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      type: json['type'] as String,
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String,
      description: json['description'] as String? ?? '',
      isSadaqahJariyah: json['isSadaqahJariyah'] as bool? ?? false,
    );
  }

  CharityLog copyWith({
    String? id,
    DateTime? date,
    String? type,
    double? amount,
    String? currency,
    String? description,
    bool? isSadaqahJariyah,
  }) {
    return CharityLog(
      id: id ?? this.id,
      date: date ?? this.date,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      description: description ?? this.description,
      isSadaqahJariyah: isSadaqahJariyah ?? this.isSadaqahJariyah,
    );
  }
}
