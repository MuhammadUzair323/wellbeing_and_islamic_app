import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../domain/focus_session.dart';
import 'session_exporter.dart';

class SharingService {
  static Future<void> sharePdf(
    List<FocusSession> sessions,
    BuildContext context, {
    Uint8List? pdfBytes,
  }) async {
    try {
      final bytes =
          pdfBytes ?? await SessionExporter.exportToPdfBytes(sessions);
      if (!context.mounted) return;

      // Save PDF to a temporary file
      final directory = await getTemporaryDirectory();
      final filePath =
          '${directory.path}/focus_sessions_${DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19)}.pdf';
      final file = File(filePath);
      await file.writeAsBytes(bytes);

      // Share the file
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          text: 'Focus sessions exported from Wellbeing & Islamic App',
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  static Future<void> shareText(String text, BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: 'Focus Session Export'),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share text: $e')),
      );
    }
  }

  static Future<void> shareCsv(String csvData, BuildContext context) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: csvData,
          subject: 'Focus Session CSV Export',
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share CSV: $e')),
      );
    }
  }
}
