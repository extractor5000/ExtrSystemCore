import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PDF workflow preserves stable invalid-input errors', () async {
    await expectLater(
      ExtrDocumentWorkflow.importPdf(
        id: 'pdf-test',
        fileName: 'broken.pdf',
        bytes: Uint8List.fromList(<int>[1, 2, 3]),
        source: ExtrDocumentInputSource.file,
      ),
      throwsA(
        isA<ExtrDocumentException>().having(
          (error) => error.code,
          'code',
          'PDF_INVALID_INPUT',
        ),
      ),
    );
  });
}
