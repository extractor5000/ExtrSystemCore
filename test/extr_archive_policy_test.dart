import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('archive readers reject empty input before ZIP decoding', () {
    expect(
      () => ExtrArchive.readMetadata(Uint8List(0)),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => ExtrArchive.extractAndVerify(Uint8List(0)),
      throwsA(isA<FormatException>()),
    );
  });
}
