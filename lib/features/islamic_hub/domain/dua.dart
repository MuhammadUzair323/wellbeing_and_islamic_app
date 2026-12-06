class Dua {
  final String id;
  final String title;
  final String arabicText;
  final String transliteration;
  final String translation;
  final String category;

  const Dua({
    required this.id,
    required this.title,
    required this.arabicText,
    required this.transliteration,
    required this.translation,
    required this.category,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'arabicText': arabicText,
        'transliteration': transliteration,
        'translation': translation,
        'category': category,
      };

  factory Dua.fromJson(Map<String, dynamic> json) => Dua(
        id: json['id'] as String,
        title: json['title'] as String,
        arabicText: json['arabicText'] as String,
        transliteration: json['transliteration'] as String,
        translation: json['translation'] as String,
        category: json['category'] as String,
      );

  Dua copyWith({
    String? id,
    String? title,
    String? arabicText,
    String? transliteration,
    String? translation,
    String? category,
  }) {
    return Dua(
      id: id ?? this.id,
      title: title ?? this.title,
      arabicText: arabicText ?? this.arabicText,
      transliteration: transliteration ?? this.transliteration,
      translation: translation ?? this.translation,
      category: category ?? this.category,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Dua &&
      other.id == id &&
      other.title == title &&
      other.arabicText == arabicText &&
      other.transliteration == transliteration &&
      other.translation == translation &&
      other.category == category;

  @override
  int get hashCode => Object.hash(
      id, title, arabicText, transliteration, translation, category);
}
