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
}
