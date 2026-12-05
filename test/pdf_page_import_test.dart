import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<Uint8List> _pdfWithPages(int count) async {
  final document = pw.Document();
  for (var index = 1; index <= count; index++) {
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (_) => pw.Center(child: pw.Text('Natív oldal $index')),
      ),
    );
  }
  return document.save();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads native PDF page count and appends native pages', () async {
    final document = await _pdfWithPages(1);
    final attachment = await _pdfWithPages(2);

    expect(await ExtrPdfPageImport.pageCount(document), 1);
    expect(await ExtrPdfPageImport.pageCount(attachment), 2);

    final merged = await ExtrPdfPageImport.appendPdfPages(
      documentBytes: document,
      attachmentBytes: attachment,
    );
    expect(await ExtrPdfPageImport.pageCount(merged), 3);
    expect(merged.sublist(0, 5), <int>[37, 80, 68, 70, 45]);
  });

  test('rejects empty and oversized input before native processing', () {
    expect(
      () => ExtrInputPolicy.validateBytes(Uint8List(0)),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => ExtrInputPolicy.validateBytes(
        Uint8List(ExtrInputPolicy.maxImportBytes + 1),
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('normalizes malformed PDF errors for page count and append', () async {
    final malformed = Uint8List.fromList(<int>[1, 2, 3]);

    try {
      await ExtrPdfPageImport.pageCount(malformed);
      fail('Expected a coded PDF error.');
    } on ExtrDocumentException catch (error) {
      expect(error.code, 'PDF_INVALID_INPUT');
    }
    try {
      await ExtrPdfPageImport.appendPdfPages(
        documentBytes: malformed,
        attachmentBytes: malformed,
      );
      fail('Expected a coded PDF error.');
    } on ExtrDocumentException catch (error) {
      expect(error.code, 'PDF_INVALID_INPUT');
    }
  });

  test('pageCountIfAvailable preserves invalid-input errors', () async {
    try {
      await ExtrPdfPageImport.pageCountIfAvailable(
        Uint8List.fromList(<int>[1, 2, 3]),
      );
      fail('Expected a coded PDF error.');
    } on ExtrDocumentException catch (error) {
      expect(error.code, 'PDF_INVALID_INPUT');
    }
  });
}
