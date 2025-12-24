import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/note.dart';

class ExportService {
  Future<void> shareAsText(Note note) async {
    final text = '''
${note.title}

Created: ${note.createdAt.toString().split('.')[0]}
Style: ${note.summaryStyle}
${note.tags.isNotEmpty ? 'Tags: ${note.tags.join(', ')}' : ''}

${note.content}

---
Original Text:
${note.originalText}
''';

    await Share.share(
      text,
      subject: note.title,
    );
  }

  Future<void> exportAsPDF(Note note) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                note.title,
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Created: ${note.createdAt.toString().split('.')[0]}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
              pw.Text(
                'Style: ${note.summaryStyle}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
              ),
              if (note.tags.isNotEmpty)
                pw.Text(
                  'Tags: ${note.tags.join(', ')}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Summary:',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                note.content,
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text(
                'Original Text:',
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                note.originalText,
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ],
          );
        },
      ),
    );

    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/${note.title.replaceAll(' ', '_')}.pdf');
      await file.writeAsBytes(await pdf.save());

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: note.title,
      );
    } catch (e) {
      throw Exception('Failed to export PDF: $e');
    }
  }

  Future<File> saveAsTextFile(Note note) async {
    final text = '''
${note.title}

Created: ${note.createdAt.toString().split('.')[0]}
Style: ${note.summaryStyle}
${note.tags.isNotEmpty ? 'Tags: ${note.tags.join(', ')}' : ''}

${note.content}

---
Original Text:
${note.originalText}
''';

    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/${note.title.replaceAll(' ', '_')}.txt');
    await file.writeAsString(text);
    return file;
  }
}
