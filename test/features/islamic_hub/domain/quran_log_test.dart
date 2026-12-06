import 'package:flutter_test/flutter_test.dart';
import 'package:wellbeing_and_islamic_app/features/islamic_hub/domain/quran_log.dart';

void main() {
  test('round-trips reading location and reflection data', () {
    final log = QuranLog(
      id: 'reading-1',
      date: DateTime(2026, 12, 1, 9),
      pagesRead: 6,
      note: 'Pages 20–25',
      surahName: 'Al-Baqarah',
      juzNumber: 2,
      lastPageRead: 25,
      reflection: 'Return to this ayah during the week.',
    );

    final restored = QuranLog.fromJson(log.toJson());

    expect(restored.id, log.id);
    expect(restored.date, log.date);
    expect(restored.pagesRead, log.pagesRead);
    expect(restored.note, log.note);
    expect(restored.surahName, log.surahName);
    expect(restored.juzNumber, log.juzNumber);
    expect(restored.lastPageRead, log.lastPageRead);
    expect(restored.reflection, log.reflection);
  });

  test('keeps older records readable and creates stable legacy IDs', () {
    final legacy = QuranLog.fromJson({
      'date': '2026-03-10T00:00:00.000',
      'pagesRead': 2,
      'note': 'legacy note',
    });

    expect(legacy.id, 'legacy_2026-03-10T00:00:00.000_2');
    expect(legacy.surahName, isNull);
    expect(legacy.reflection, isNull);
  });
}
