import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/error/failures.dart';
import '../domain/services/label_printer.dart';

/// Places the label image at its real size on a page, then prints or
/// shares it with the `printing` plugin. Works offline.
class PdfLabelPrinter implements LabelPrinter {
  @override
  Future<void> printLabel(LabelImage label) async {
    final bytes = await _buildPdf(label);
    try {
      await Printing.layoutPdf(name: label.title, onLayout: (_) async => bytes);
    } on Object {
      // The plugin's errors are technical; the UI shows a friendly message.
      throw const UnknownFailure('Could not print the label.');
    }
  }

  @override
  Future<void> shareLabel(LabelImage label) async {
    final bytes = await _buildPdf(label);
    try {
      await Printing.sharePdf(bytes: bytes, filename: _fileName(label.title));
    } on Object {
      throw const UnknownFailure('Could not share the label.');
    }
  }

  Future<Uint8List> _buildPdf(LabelImage label) {
    final document = pw.Document(title: label.title, creator: 'Stashly');
    final image = pw.MemoryImage(label.pngBytes);
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(12 * PdfPageFormat.mm),
        build: (context) => pw.Align(
          alignment: pw.Alignment.topLeft,
          child: pw.Image(
            image,
            width: label.widthMillimeters * PdfPageFormat.mm,
          ),
        ),
      ),
    );
    return document.save();
  }

  /// A file name without characters that file systems reject.
  static String _fileName(String title) {
    final safe = title.replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ').trim();
    return '${safe.isEmpty ? 'stashly-label' : safe}.pdf';
  }
}
