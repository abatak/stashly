import 'dart:typed_data';

/// A rendered QR label, ready to print or share.
class LabelImage {
  const LabelImage({
    required this.pngBytes,
    required this.title,
    required this.widthMillimeters,
  });

  /// The label as a PNG, rendered by the app so every script prints
  /// correctly without bundling fonts.
  final Uint8List pngBytes;

  /// Used as the document and file name.
  final String title;

  /// Printed width of the label on paper.
  final double widthMillimeters;
}

/// Prints or shares a QR label as a PDF.
abstract interface class LabelPrinter {
  /// Opens the system print dialog.
  Future<void> printLabel(LabelImage label);

  /// Opens the share sheet with the label as a PDF file.
  Future<void> shareLabel(LabelImage label);
}
