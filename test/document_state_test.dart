import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps all document states and stable error classes', () {
    expect(const ExtrDocumentState.empty().kind, ExtrDocumentStateKind.empty);
    expect(const ExtrDocumentState.loading().isTerminal, isFalse);
    expect(
      const ExtrDocumentState.success().kind,
      ExtrDocumentStateKind.success,
    );
    expect(
      ExtrDocumentState.failure(
        const ExtrDocumentException('DOCUMENT_CHECKSUM_MISMATCH', 'checksum'),
      ).kind,
      ExtrDocumentStateKind.corrupt,
    );
    expect(
      ExtrDocumentState.failure(
        const ExtrDocumentException('DOCUMENT_PERMISSION_DENIED', 'permission'),
      ).kind,
      ExtrDocumentStateKind.permissionDenied,
    );
    expect(
      ExtrDocumentState.failure(
        const ExtrDocumentException('PDF_NATIVE_UNAVAILABLE', 'native'),
      ).kind,
      ExtrDocumentStateKind.unsupported,
    );
  });
}
