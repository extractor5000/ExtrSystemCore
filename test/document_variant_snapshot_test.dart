import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('workflow snapshot preserves every document variant', () {
    final original = Uint8List.fromList(<int>[1, 2]);
    final display = Uint8List.fromList(<int>[3, 4]);
    final corrected = Uint8List.fromList(<int>[5, 6]);
    final pdfExport = Uint8List.fromList(<int>[7, 8]);
    final ocr = Uint8List.fromList(<int>[9, 10]);
    final result = ExtrDocumentWorkflowResult(
      document: ExtrDocumentRecord(
        id: 'variant-test',
        fileName: 'variant.txt',
        original: ExtrDocumentVariant(
          kind: ExtrDocumentVariantKind.original,
          bytes: original,
        ),
        display: ExtrDocumentVariant(
          kind: ExtrDocumentVariantKind.display,
          bytes: display,
        ),
        corrected: ExtrDocumentVariant(
          kind: ExtrDocumentVariantKind.corrected,
          bytes: corrected,
        ),
        pdfExport: ExtrDocumentVariant(
          kind: ExtrDocumentVariantKind.pdfExport,
          bytes: pdfExport,
        ),
        ocr: ExtrDocumentVariant(kind: ExtrDocumentVariantKind.ocr, bytes: ocr),
      ),
      source: ExtrDocumentInputSource.file,
      attachments: const <ExtrAttachment>[],
      summary: ExtrAttachmentSummary.from(const <ExtrAttachment>[]),
    );

    final restored = ExtrDocumentWorkflowResult.fromBytes(result.toBytes());
    expect(restored.document.display?.bytes, display);
    expect(restored.document.corrected?.bytes, corrected);
    expect(restored.document.pdfExport?.bytes, pdfExport);
    expect(restored.document.ocr?.bytes, ocr);
  });
}
