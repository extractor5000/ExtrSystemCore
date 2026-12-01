import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'extr_pdf_design.dart';

enum ExtrPdfOrientation { portrait, landscape }

/// Shared report generator. Modules supply content and select a profile; the
/// Shell and standalone applications receive the same document structure.
abstract final class ExtrPdfEngine {
  static pw.ThemeData? _defaultTheme;

  /// Loads the shared Unicode-capable PDF theme shipped by Core.
  static Future<pw.ThemeData> defaultTheme() async {
    if (_defaultTheme != null) return _defaultTheme!;
    final regular = pw.Font.ttf(
      await rootBundle.load(
        'packages/extr_system_core/assets/fonts/Roboto-Regular.ttf',
      ),
    );
    final medium = pw.Font.ttf(
      await rootBundle.load(
        'packages/extr_system_core/assets/fonts/Roboto-Medium.ttf',
      ),
    );
    return _defaultTheme = pw.ThemeData.withFont(
      base: regular,
      bold: medium,
      italic: regular,
      boldItalic: medium,
    );
  }

  static Future<Uint8List> report({
    required String title,
    required String moduleId,
    required Iterable<String> lines,
    ExtrPdfProfile profile = ExtrPdfProfile.standard,
    ExtrPdfTemplate template = ExtrPdfTemplate.generic,
    ExtrPdfOrientation orientation = ExtrPdfOrientation.portrait,
    pw.ThemeData? theme,
  }) async {
    final design = ExtrPdfDesign(profile: profile, template: template);
    final document = pw.Document(
      title: title,
      creator: 'ExtrSystem',
      theme: theme ?? await defaultTheme(),
    );
    final pageFormat = orientation == ExtrPdfOrientation.landscape
        ? PdfPageFormat.a4.landscape
        : PdfPageFormat.a4;
    final content = lines.toList(growable: false);
    document.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.fromLTRB(
          design.pageMargin,
          design.pageMargin,
          design.pageMargin,
          design.pageMargin + 12,
        ),
        header: (_) => _header(design, title, moduleId),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: design.caption,
          ),
        ),
        build: (_) => [
          if (content.isEmpty)
            pw.Text('Nincs adat.', style: design.body)
          else
            for (final line in content) _entry(design, line),
        ],
      ),
    );
    return document.save();
  }

  static pw.Widget _header(
    ExtrPdfDesign design,
    String title,
    String moduleId,
  ) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 16),
    padding: const pw.EdgeInsets.only(bottom: 8),
    decoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: design.line)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Expanded(child: pw.Text(title, style: design.title)),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(design.templateSpec.label, style: design.caption),
            pw.Text(moduleId, style: design.caption),
          ],
        ),
      ],
    ),
  );

  static pw.Widget _entry(ExtrPdfDesign design, String text) => pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(bottom: 7),
    padding: const pw.EdgeInsets.fromLTRB(9, 7, 9, 7),
    decoration: pw.BoxDecoration(
      color: design.softFill,
      border: pw.Border(left: pw.BorderSide(color: design.accent, width: 2)),
    ),
    child: pw.Text(text, style: design.body),
  );
}
