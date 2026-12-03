import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'extr_document.dart';
import 'extr_document_error.dart';
import 'extr_input_policy.dart';

/// Shared derived-image pipeline for document and attachment PDF exports.
///
/// The imported bytes are never changed. The returned variant is a derived
/// display/export representation with orientation applied and a bounded width.
abstract final class ExtrImagePipeline {
  static ExtrDocumentVariant normalize(
    Uint8List original, {
    int maxWidth = 2400,
    int quality = 90,
  }) {
    ExtrInputPolicy.validateBytes(original, label: 'A képbemenet');
    if (maxWidth < 1 || quality < 1 || quality > 100) {
      throw ArgumentError('Érvénytelen képpipeline-paraméter.');
    }
    final decoded = img.decodeImage(original);
    if (decoded == null) {
      throw const ExtrDocumentException(
        'IMAGE_DECODE_FAILED',
        'A kép nem dekódolható.',
      );
    }
    final oriented = img.bakeOrientation(decoded);
    final bounded = oriented.width > maxWidth
        ? img.copyResize(oriented, width: maxWidth)
        : oriented;
    final bytes = Uint8List.fromList(img.encodeJpg(bounded, quality: quality));
    return ExtrDocumentVariant(
      kind: ExtrDocumentVariantKind.display,
      bytes: bytes,
    );
  }
}
