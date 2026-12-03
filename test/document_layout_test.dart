import 'dart:convert';
import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('paginates UTF-8 text while preserving the original variant', () {
    final bytes = Uint8List.fromList(utf8.encode('első\nmásodik\nharmadik'));
    final document = ExtrDocumentRecord(
      id: 'doc-1',
      fileName: 'jegyzet.txt',
      original: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.original,
        bytes: bytes,
      ),
    );

    final paginated = ExtrDocumentLayout.paginateText(
      document,
      linesPerPage: 2,
    );

    expect(paginated.parts.map((part) => part.label), ['1 / 2', '2 / 2']);
    expect(paginated.original.bytes, bytes);
    expect(
      utf8.decode(ExtrDocumentLayout.pageBytes(paginated, 2, linesPerPage: 2)),
      'harmadik',
    );
  });

  test('rejects invalid page numbers', () {
    final document = ExtrDocumentRecord(
      id: 'doc-2',
      fileName: 'empty.txt',
      original: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.original,
        bytes: Uint8List.fromList(utf8.encode('text')),
      ),
    );
    expect(() => ExtrDocumentLayout.pageBytes(document, 2), throwsRangeError);
  });
}
