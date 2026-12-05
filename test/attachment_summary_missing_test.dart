import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unknown native PDF page count is reported as missing', () {
    final summary = ExtrAttachmentSummary.from(<ExtrAttachment>[
      ExtrAttachment(
        id: 'pdf',
        fileName: 'unknown.pdf',
        bytes: Uint8List.fromList(<int>[37, 80, 68, 70, 45]),
        kind: ExtrAttachmentKind.pdf,
      ),
      ExtrAttachment(
        id: 'image',
        fileName: 'scan.png',
        bytes: Uint8List.fromList(<int>[1]),
        kind: ExtrAttachmentKind.image,
      ),
    ]);

    expect(summary.attachmentPages, 1);
    expect(summary.missing, 1);
    expect(summary.pdfs, 1);
    expect(summary.images, 1);
  });
}
