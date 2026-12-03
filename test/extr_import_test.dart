import 'dart:convert';
import 'dart:typed_data';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'text and JSON imports reject empty bytes through the shared policy',
    () {
      expect(
        () => ExtrImport.text(Uint8List(0)),
        throwsA(
          isA<ExtrDocumentException>().having(
            (error) => error.code,
            'code',
            'INPUT_EMPTY',
          ),
        ),
      );
      expect(
        () => ExtrImport.json(Uint8List(0)),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('CSV import keeps valid parsing after policy validation', () {
    final bytes = Uint8List.fromList(utf8.encode('name,value\nalpha,1'));
    expect(ExtrImport.csv(bytes), <List<String>>[
      <String>['name', 'value'],
      <String>['alpha', '1'],
    ]);
  });
}
