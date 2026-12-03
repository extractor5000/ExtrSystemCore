import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('normalizes a derived image without changing the original', () {
    final original = Uint8List.fromList(
      img.encodePng(img.Image(width: 4, height: 2)),
    );

    final variant = ExtrImagePipeline.normalize(original, maxWidth: 3);

    expect(variant.kind, ExtrDocumentVariantKind.display);
    expect(variant.bytes, isNotEmpty);
    expect(variant.checksum, isNot(ExtrSha256.bytes(original)));
    expect(original, isNotEmpty);
  });

  test('rejects invalid image bytes', () {
    expect(
      () => ExtrImagePipeline.normalize(Uint8List.fromList([1, 2, 3])),
      throwsA(
        isA<ExtrDocumentException>().having(
          (error) => error.code,
          'code',
          'IMAGE_DECODE_FAILED',
        ),
      ),
    );
  });

  test('rejects empty and oversized images before decoding', () {
    expect(
      () => ExtrImagePipeline.normalize(Uint8List(0)),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => ExtrImagePipeline.normalize(
        Uint8List(ExtrInputPolicy.maxImportBytes + 1),
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
