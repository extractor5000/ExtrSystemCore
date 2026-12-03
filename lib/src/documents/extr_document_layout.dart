import 'dart:convert';
import 'dart:typed_data';

import 'extr_document.dart';
import 'extr_input_policy.dart';

/// Deterministic text layout that creates derived page parts without changing
/// the imported original bytes.
abstract final class ExtrDocumentLayout {
  static ExtrDocumentRecord paginateText(
    ExtrDocumentRecord document, {
    int linesPerPage = 48,
  }) {
    if (linesPerPage < 1) throw ArgumentError.value(linesPerPage);
    ExtrInputPolicy.validateBytes(
      document.original.bytes,
      label: 'A dokumentum',
    );
    final text = utf8.decode(document.original.bytes, allowMalformed: false);
    final lines = text.split(RegExp(r'\r?\n'));
    final total = (lines.length / linesPerPage).ceil().clamp(1, lines.length);
    final parts = <ExtrDocumentPart>[];
    for (var index = 0; index < total; index++) {
      parts.add(
        ExtrDocumentPart(
          index: index + 1,
          total: total,
          label: '${index + 1} / $total',
        ),
      );
    }
    return ExtrDocumentRecord(
      id: document.id,
      fileName: document.fileName,
      original: document.original,
      display: document.display,
      corrected: document.corrected,
      pdfExport: document.pdfExport,
      ocr: document.ocr,
      parts: parts,
    );
  }

  static Uint8List pageBytes(
    ExtrDocumentRecord document,
    int page, {
    int linesPerPage = 48,
  }) {
    final laidOut = paginateText(document, linesPerPage: linesPerPage);
    if (page < 1 || page > laidOut.parts.length) {
      throw RangeError.range(page, 1, laidOut.parts.length);
    }
    final lines = utf8.decode(document.original.bytes).split(RegExp(r'\r?\n'));
    final start = (page - 1) * linesPerPage;
    final end = (start + linesPerPage).clamp(start, lines.length);
    return Uint8List.fromList(
      utf8.encode(lines.sublist(start, end).join('\n')),
    );
  }
}
