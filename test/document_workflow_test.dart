import 'dart:convert';
import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('text import paginates and summarizes attachments', () {
    final attachment = ExtrAttachment(
      id: 'a1',
      fileName: 'scan.txt',
      bytes: Uint8List.fromList(utf8.encode('attachment')),
      kind: ExtrAttachmentKind.document,
    );
    final result = ExtrDocumentWorkflow.importText(
      id: 'doc-1',
      fileName: 'input.txt',
      bytes: Uint8List.fromList(utf8.encode('one\ntwo\nthree')),
      source: ExtrDocumentInputSource.gallery,
      attachments: [attachment],
      linesPerPage: 2,
    );
    expect(result.source, ExtrDocumentInputSource.gallery);
    expect(result.document.parts, hasLength(2));
    expect(result.summary.originalDocuments, 1);
    expect(result.summary.other, 1);
  });

  test('invalid image import preserves a stable error code', () {
    expect(
      () => ExtrDocumentWorkflow.importImage(
        id: 'doc-2',
        fileName: 'camera.jpg',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        source: ExtrDocumentInputSource.camera,
      ),
      throwsA(
        isA<ExtrDocumentException>().having(
          (error) => error.code,
          'code',
          'IMAGE_DECODE_FAILED',
        ),
      ),
    );
  });

  test('workflow snapshot restores and rejects checksum tampering', () {
    final result = ExtrDocumentWorkflow.importText(
      id: 'doc-3',
      fileName: 'saved.txt',
      bytes: Uint8List.fromList(utf8.encode('saved')),
      source: ExtrDocumentInputSource.file,
      attachments: [
        ExtrAttachment(
          id: 'split',
          fileName: 'pages.txt',
          bytes: Uint8List.fromList(utf8.encode('pages')),
          kind: ExtrAttachmentKind.document,
          splitParts: const [
            ExtrDocumentPart(index: 1, total: 2, label: '1 / 2'),
            ExtrDocumentPart(index: 2, total: 2, label: '2 / 2'),
          ],
        ),
      ],
    );
    final restored = ExtrDocumentWorkflowResult.fromBytes(result.toBytes());
    expect(
      restored.document.original.checksum,
      result.document.original.checksum,
    );
    expect(restored.source, ExtrDocumentInputSource.file);
    expect(restored.summary.splitParts, 2);

    final tampered = result.toBytes();
    tampered[tampered.length - 2] ^= 1;
    expect(
      () => ExtrDocumentWorkflowResult.fromBytes(tampered),
      throwsA(isA<ExtrDocumentException>()),
    );
  });
}
