import 'dart:typed_data';

import 'extr_document_error.dart';

/// Shared bounds and input validation for imported document-like byte streams.
abstract final class ExtrInputPolicy {
  static const int maxImportBytes = 64 * 1024 * 1024;

  static void validateBytes(Uint8List bytes, {String label = 'A bemenet'}) {
    if (bytes.isEmpty) {
      throw ExtrDocumentException('INPUT_EMPTY', '$label nem lehet üres.');
    }
    if (bytes.length > maxImportBytes) {
      throw ExtrDocumentException(
        'INPUT_TOO_LARGE',
        '$label túl nagy (legfeljebb 64 MiB engedélyezett).',
      );
    }
  }
}
