import 'dart:typed_data';

/// Shared bounds and input validation for imported document-like byte streams.
abstract final class ExtrInputPolicy {
  static const int maxImportBytes = 64 * 1024 * 1024;

  static void validateBytes(Uint8List bytes, {String label = 'A bemenet'}) {
    if (bytes.isEmpty) throw FormatException('$label nem lehet üres.');
    if (bytes.length > maxImportBytes) {
      throw FormatException(
        '$label túl nagy (legfeljebb 64 MiB engedélyezett).',
      );
    }
  }
}
