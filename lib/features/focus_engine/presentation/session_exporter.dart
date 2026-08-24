import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/focus_session.dart';

class SessionExporter {
  const SessionExporter._();
  static String exportToCsv(List<FocusSession> sessions) {
    if (sessions.isEmpty) return '';
    final buffer = StringBuffer();
    // Header
    buffer.writeln('ID,Start Time,Duration (minutes),Label,End Time');
    // Data rows
    for (final session in sessions) {
      final escapedLabel = session.label.contains(',') 
          ? '"${session.label.replaceAll('"', '""')}"' 
          : session.label;
      buffer.writeln(
          '${session.id},${session.startTime.toIso8601String()},${session.durationMinutes},$escapedLabel,${session.endTime.toIso8601String()}');
    }
    return buffer.toString();
  }

  static String exportToText(List<FocusSession> sessions) {
    if (sessions.isEmpty) return 'No sessions to export';
    final buffer = StringBuffer();
    buffer.writeln('Focus Sessions Export');
    buffer.writeln('Generated: ${DateTime.now().toString()}');
    buffer.writeln('');
    
    for (final session in sessions) {
      buffer.writeln('Session: ${session.label}');
      buffer.writeln('ID: ${session.id}');
      buffer.writeln('Start Time: ${session.formattedDate} at ${session.formattedTime}');
      buffer.writeln('Duration: ${session.durationLabel}');
      buffer.writeln('End Time: ${session.endTime.toIso8601String()}');
      buffer.writeln('---');
    }
    
    return buffer.toString();
  }

  static pw.Document createPdf(List<FocusSession> sessions) {
    final doc = pw.Document();
    
    // Title
    doc.addPage(pw.Page(
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('Focus Sessions Export',
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text('Generated: ${DateTime.now().toIso8601String()}'),
            pw.SizedBox(height: 30),
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: pw.FlexColumnWidth(1),
                1: pw.FlexColumnWidth(2),
                2: pw.FlexColumnWidth(2),
                3: pw.FlexColumnWidth(1),
                4: pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text('ID', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text('Start Time', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text('Duration', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text('Label', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text('End Time', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    ),
                  ],
                ),
                ...sessions.map((session) => pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text(session.id),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text(session.formattedDate),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text(session.durationLabel),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text(session.label),
                    ),
                    pw.Padding(
                      padding: pw.EdgeInsets.all(8),
                      child: pw.Text(session.formattedTime),
                    ),
                  ],
                )),
              ],
            ),
          ],
        );
      },
    ));
    return doc;
  }

    static Future<Uint8List> exportToPdfBytes(List<FocusSession> sessions) async {
    try {
      final doc = createPdf(sessions);
      return await doc.save();
    } catch (e) {
      rethrow;
    }
  }
}