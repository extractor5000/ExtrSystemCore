import 'dart:typed_data';

import 'package:pdf_manipulator/pdf_manipulator.dart';

import '../documents/extr_input_policy.dart';
import '../documents/extr_document_error.dart';

/// Native PDF page operations shared by the Shell and standalone modules.
///
/// This adapter preserves PDF pages as PDF pages. It never rasterizes a PDF
/// attachment into an image, so page geometry, text, links and vector content
/// remain native in the resulting document.
abstract final class ExtrPdfPageImport {
  /// Returns the native page count when the runtime is available.
  /// A missing runtime does not block storing a valid PDF attachment.
  static Future<int?> pageCountIfAvailable(Uint8List pdfBytes) async {
    try {
      return await pageCount(pdfBytes);
    } on ExtrDocumentException catch (error) {
      if (error.code == 'PDF_NATIVE_UNAVAILABLE') return null;
      rethrow;
    }
  }

  /// Reads the actual page count from a PDF byte sequence.
  static Future<int> pageCount(Uint8List pdfBytes) async {
    ExtrInputPolicy.validateBytes(pdfBytes, label: 'A PDF-bemenet');
    _requirePdf(pdfBytes);
    final engine = Pdf();
    try {
      try {
        final info = await engine.info(PdfInput(MemorySource(pdfBytes)));
        return info.pageCount;
      } catch (error) {
        if (_isUnavailable(error)) {
          throw const ExtrDocumentException(
            'PDF_NATIVE_UNAVAILABLE',
            'A natív PDF-motor ezen a platformon nem érhető el.',
          );
        }
        throw ExtrDocumentException(
          'PDF_INVALID_INPUT',
          'Érvénytelen vagy olvashatatlan PDF-bemenet: $error',
        );
      }
    } finally {
      await engine.dispose();
    }
  }

  /// Appends every native page from [attachmentBytes] to [documentBytes].
  static Future<Uint8List> appendPdfPages({
    required Uint8List documentBytes,
    required Uint8List attachmentBytes,
  }) async {
    ExtrInputPolicy.validateBytes(documentBytes, label: 'A dokumentum-PDF');
    ExtrInputPolicy.validateBytes(attachmentBytes, label: 'A melléklet-PDF');
    _requirePdf(documentBytes);
    _requirePdf(attachmentBytes);

    final engine = Pdf();
    final output = MemorySink();
    try {
      try {
        await engine.rewrite(PdfInput(MemorySource(documentBytes)), output, (
          editor,
        ) async {
          await editor.appendPages(PdfInput(MemorySource(attachmentBytes)));
        });
        return output.takeBytes();
      } catch (error) {
        if (_isUnavailable(error)) {
          throw const ExtrDocumentException(
            'PDF_NATIVE_UNAVAILABLE',
            'A natív PDF-motor ezen a platformon nem érhető el.',
          );
        }
        throw ExtrDocumentException(
          'PDF_INVALID_PAGE',
          'Érvénytelen vagy olvashatatlan PDF-oldal: $error',
        );
      }
    } finally {
      await engine.dispose();
    }
  }

  static void _requirePdf(Uint8List bytes) {
    if (bytes.length < 5 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46 ||
        bytes[4] != 0x2D) {
      throw const ExtrDocumentException(
        'PDF_INVALID_INPUT',
        'Érvénytelen PDF-bájtsorozat.',
      );
    }
  }

  static bool _isUnavailable(Object error) =>
      error.toString().contains('Couldn\'t resolve native function') ||
      error.toString().contains('Failed to load dynamic library');
}
