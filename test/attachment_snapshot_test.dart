import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('round-trips attachment order, bytes and metadata', () {
    final attachments = [
      ExtrAttachment(
        id: 'second',
        fileName: 'second.txt',
        bytes: Uint8List.fromList('second'.codeUnits),
        kind: ExtrAttachmentKind.document,
        splitParts: const [
          ExtrDocumentPart(index: 1, total: 2, label: '1 / 2'),
          ExtrDocumentPart(index: 2, total: 2, label: '2 / 2'),
        ],
      ),
      ExtrAttachment(
        id: 'first',
        fileName: 'first.png',
        bytes: Uint8List.fromList([1, 2, 3]),
        kind: ExtrAttachmentKind.image,
      ),
    ];

    final restored = ExtrAttachmentSnapshot.decode(
      ExtrAttachmentSnapshot.encode(attachments),
    );
    expect(restored.map((item) => item.id), ['second', 'first']);
    expect(restored.first.bytes, attachments.first.bytes);
    expect(restored.first.splitParts, hasLength(2));
  });

  test('rejects tampered attachment snapshot bytes', () {
    final snapshot = ExtrAttachmentSnapshot.encode([
      ExtrAttachment(
        id: 'one',
        fileName: 'one.txt',
        bytes: Uint8List.fromList([1]),
        kind: ExtrAttachmentKind.document,
      ),
    ]);
    final text = String.fromCharCodes(snapshot).replaceFirst('AQ==', 'Ag==');
    expect(
      () => ExtrAttachmentSnapshot.decode(Uint8List.fromList(text.codeUnits)),
      throwsA(
        isA<ExtrDocumentException>().having(
          (error) => error.code,
          'code',
          'ATTACHMENT_CHECKSUM_MISMATCH',
        ),
      ),
    );
  });
}
