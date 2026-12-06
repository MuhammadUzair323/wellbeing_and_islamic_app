import 'package:flutter_test/flutter_test.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/domain/focus_session.dart';
import 'package:wellbeing_and_islamic_app/features/focus_engine/presentation/session_exporter.dart';

void main() {
  test('CSV escapes delimiters, quotes, and embedded newlines', () {
    final session = FocusSession(
      id: 'one',
      startTime: DateTime(2026, 4, 12, 9),
      durationMinutes: 45,
      label: 'Deep, work',
      notes: 'Read "carefully"\nthen reflect',
      interruptionCount: 2,
    );

    final csv = SessionExporter.exportToCsv([session]);

    expect(csv, contains('"Deep, work"'));
    expect(csv, contains('"Read ""carefully""\nthen reflect"'));
    expect(
      csv,
      contains(',Category,Session Type,Completed,Interruptions,Notes,End Time'),
    );
    expect(csv.trim().split('\n').first, contains('Session Type'));
  });

  test('empty exports are explicit and PDF output is valid', () async {
    expect(SessionExporter.exportToCsv([]), isEmpty);
    expect(SessionExporter.exportToText([]), 'No sessions to export');

    final bytes = await SessionExporter.exportToPdfBytes([]);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(SessionExporter.exportToJson([]), '[]');
  });

  test('JSON export preserves Unicode, null fields and escaped text', () {
    final session = FocusSession(
      id: 'one',
      startTime: DateTime.utc(2026, 4, 12, 9),
      durationMinutes: 45,
      label: 'مراجعة "القرآن"',
      notes: 'line one\nline two',
    );

    final json = SessionExporter.exportToJson([session]);

    expect(json, contains(r'"label": "مراجعة \"القرآن\""'));
    expect(json, contains(r'"notes": "line one\nline two"'));
    expect(json, contains('"completedAt": null'));
  });

  test('text export keeps multiline labels and notes on their own record lines',
      () {
    final session = FocusSession(
      id: 'one',
      startTime: DateTime(2026, 4, 12, 9),
      durationMinutes: 45,
      label: 'Deep work\ncontinued',
      notes: 'First line\r\nSecond line',
    );

    final text = SessionExporter.exportToText([session]);

    expect(text, contains(r'Session: Deep work\ncontinued'));
    expect(text, contains(r'Notes: First line\r\nSecond line'));
    expect(text, isNot(contains('Session: Deep work\ncontinued')));
  });

  test('PDF export spans multiple pages for substantial history', () async {
    final sessions = List.generate(
      80,
      (index) => FocusSession(
        id: '$index',
        startTime: DateTime(2026, 4, 12).add(Duration(minutes: index)),
        durationMinutes: 45,
        label: index == 0 ? 'مراجعة القرآن' : 'Focus session $index',
        notes: 'Progress notes for session $index',
      ),
    );

    final bytes = await SessionExporter.exportToPdfBytes(sessions);

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });
}
