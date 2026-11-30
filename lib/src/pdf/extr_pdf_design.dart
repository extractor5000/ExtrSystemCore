import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

enum ExtrPdfProfile {
  standard,
  detailed,
  compact,
  printOptimized,
  attachmentFocused,
  diagnostic,
}

/// Central PDF tokens. Modules provide content and select a relevant profile.
final class ExtrPdfDesign {
  const ExtrPdfDesign({this.profile = ExtrPdfProfile.standard});

  final ExtrPdfProfile profile;

  PdfColor get accent => PdfColor.fromInt(
    profile == ExtrPdfProfile.printOptimized ? 0xFF334155 : 0xFF5B4BDB,
  );
  PdfColor get ink => PdfColor.fromInt(0xFF1F2937);
  PdfColor get muted => PdfColor.fromInt(0xFF64748B);
  PdfColor get line => PdfColor.fromInt(0xFFE2E8F0);
  PdfColor get softFill => PdfColor.fromInt(0xFFF8FAFC);
  double get pageMargin => profile == ExtrPdfProfile.compact ? 28 : 40;
  double get bodySize => profile == ExtrPdfProfile.compact ? 8.5 : 9.5;

  pw.TextStyle get title =>
      pw.TextStyle(fontSize: 19, fontWeight: pw.FontWeight.bold, color: ink);
  pw.TextStyle get section =>
      pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: accent);
  pw.TextStyle get body => pw.TextStyle(fontSize: bodySize, color: ink);
  pw.TextStyle get caption => pw.TextStyle(fontSize: 8, color: muted);
}
