/// Represents a single Quran reading session.
class QuranLog {
  final String id;
  final DateTime date;
  final int pagesRead;
  final String? note;
  final String? surahName;
  final int? juzNumber;
  final int? lastPageRead;
  final String? reflection;

  const QuranLog({
    this.id = '',
    required this.date,
    required this.pagesRead,
    this.note,
    this.surahName,
    this.juzNumber,
    this.lastPageRead,
    this.reflection,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'pagesRead': pagesRead,
        'note': note,
        'surahName': surahName,
        'juzNumber': juzNumber,
        'lastPageRead': lastPageRead,
        'reflection': reflection,
      };

  factory QuranLog.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['date'] as String);
    final pagesRead = json['pagesRead'] as int;
    final id = json['id'] as String?;
    return QuranLog(
      id: id == null || id.trim().isEmpty
          ? 'legacy_${date.toIso8601String()}_$pagesRead'
          : id,
      date: date,
      pagesRead: pagesRead,
      note: json['note'] as String?,
      surahName: json['surahName'] as String?,
      juzNumber: json['juzNumber'] as int?,
      lastPageRead: json['lastPageRead'] as int?,
      reflection: json['reflection'] as String?,
    );
  }

  QuranLog copyWith({
    String? id,
    DateTime? date,
    int? pagesRead,
    String? note,
    String? surahName,
    int? juzNumber,
    int? lastPageRead,
    String? reflection,
  }) {
    return QuranLog(
      id: id ?? this.id,
      date: date ?? this.date,
      pagesRead: pagesRead ?? this.pagesRead,
      note: note ?? this.note,
      surahName: surahName ?? this.surahName,
      juzNumber: juzNumber ?? this.juzNumber,
      lastPageRead: lastPageRead ?? this.lastPageRead,
      reflection: reflection ?? this.reflection,
    );
  }
}
