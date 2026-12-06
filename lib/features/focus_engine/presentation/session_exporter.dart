import 'dart:convert';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/focus_session.dart';

class SessionExporter {
  const SessionExporter._();

  static const _headers = [
    'ID',
    'Start Time',
    'Duration (minutes)',
    'Label',
    'Category',
    'Session Type',
    'Completed',
    'Interruptions',
    'Notes',
    'End Time',
  ];

  static String exportToCsv(List<FocusSession> sessions) {
    if (sessions.isEmpty) return '';
    final buffer = StringBuffer()..writeln(_headers.map(_csvField).join(','));
    for (final session in sessions) {
      final values = [
        session.id,
        session.startTime.toIso8601String(),
        session.durationMinutes.toString(),
        session.label,
        session.category.label,
        session.sessionType.label,
        session.isCompleted.toString(),
        session.interruptionCount.toString(),
        session.notes ?? '',
        session.endTime.toIso8601String(),
      ];
      buffer.writeln(values.map(_csvField).join(','));
    }
    return buffer.toString();
  }

  static String exportToText(List<FocusSession> sessions) {
    if (sessions.isEmpty) return 'No sessions to export';
    final buffer = StringBuffer()
      ..writeln('Focus Sessions Export')
      ..writeln('Generated: ${DateTime.now().toIso8601String()}')
      ..writeln();

    for (final session in sessions) {
      buffer
        ..writeln('Session: ${_textField(session.label)}')
        ..writeln('ID: ${_textField(session.id)}')
        ..writeln(
          'Start Time: ${session.formattedDate} at ${session.formattedTime}',
        )
        ..writeln('Duration: ${session.durationLabel}')
        ..writeln('Category: ${session.category.label}')
        ..writeln('Type: ${session.sessionType.label}')
        ..writeln('Completed: ${session.isCompleted}')
        ..writeln('Interruptions: ${session.interruptionCount}')
        ..writeln('End Time: ${session.endTime.toIso8601String()}');
      if (session.notes?.isNotEmpty == true) {
        buffer.writeln('Notes: ${_textField(session.notes!)}');
      }
      buffer.writeln('---');
    }

    return buffer.toString();
  }

  static String exportToJson(List<FocusSession> sessions) {
    return const JsonEncoder.withIndent('  ').convert(
      sessions.map((session) => session.toJson()).toList(),
    );
  }

  static pw.Document createPdf(List<FocusSession> sessions) {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Focus Sessions Export',
              style: const pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Text('Generated: ${DateTime.now().toIso8601String()}'),
          if (sessions.any(_containsNonLatinCharacters))
            pw.Text(
              'Non-Latin characters are shown as Unicode code points in this PDF.',
              style: const pw.TextStyle(fontSize: 8),
            ),
          pw.SizedBox(height: 16),
          if (sessions.isEmpty)
            pw.Text('No sessions to export.')
          else
            pw.TableHelper.fromTextArray(
              headers: _headers,
              data: sessions.map((session) {
                return [
                  _pdfField(session.id),
                  session.startTime.toIso8601String(),
                  session.durationMinutes.toString(),
                  _pdfField(session.label),
                  session.category.label,
                  session.sessionType.label,
                  session.isCompleted ? 'Yes' : 'No',
                  session.interruptionCount.toString(),
                  _pdfField(session.notes ?? ''),
                  session.endTime.toIso8601String(),
                ];
              }).toList(),
              headerStyle: const pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.blueGrey800,
              ),
              cellPadding: const pw.EdgeInsets.all(5),
              cellStyle: const pw.TextStyle(fontSize: 8),
              border: pw.TableBorder.all(color: PdfColors.grey400),
            ),
        ],
      ),
    );
    return doc;
  }

  static Future<Uint8List> exportToPdfBytes(
    List<FocusSession> sessions,
  ) async {
    return createPdf(sessions).save();
  }

  static String _csvField(String value) {
    if (!value.contains(',') &&
        !value.contains('"') &&
        !value.contains('\n') &&
        !value.contains('\r')) {
      return value;
    }
    return '"${value.replaceAll('"', '""')}"';
  }

  static String _textField(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('\r', r'\r')
      .replaceAll('\n', r'\n');

  static bool _containsNonLatinCharacters(FocusSession session) => [
        session.id,
        session.label,
        session.notes ?? ''
      ].any((value) => value.runes.any((rune) => rune > 0xff));

  static String _pdfField(String value) {
    final buffer = StringBuffer();
    for (final rune in value.runes) {
      if (rune == 0x0a) {
        buffer.write(r'\n');
      } else if (rune == 0x0d) {
        buffer.write(r'\r');
      } else if (rune == 0x09) {
        buffer.write(r'\t');
      } else if (rune < 0x20 || rune > 0xff) {
        buffer.write("\\u{${rune.toRadixString(16).padLeft(4, '0')}}");
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }
}
