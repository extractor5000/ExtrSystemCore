import 'dart:convert';
import 'dart:typed_data';

import '../archive/extr_archive.dart';
import '../documents/extr_input_policy.dart';

abstract final class ExtrImport {
  static String text(Uint8List bytes) {
    ExtrInputPolicy.validateBytes(bytes, label: 'A szöveges import');
    return utf8.decode(bytes);
  }

  static Object? json(Uint8List bytes) => jsonDecode(text(bytes));

  static List<List<String>> csv(Uint8List bytes) {
    final lines = text(bytes).split(RegExp(r'\r?\n'));
    return [
      for (final line in lines)
        if (line.isNotEmpty) _parseCsvLine(line),
    ];
  }

  static Map<String, Uint8List> zip(Uint8List bytes) {
    ExtrInputPolicy.validateBytes(bytes, label: 'A ZIP-import');
    return ExtrArchive.extractAndVerify(bytes);
  }

  static List<String> _parseCsvLine(String line) {
    final fields = <String>[];
    final current = StringBuffer();
    var quoted = false;
    for (var i = 0; i < line.length; i++) {
      final character = line[i];
      if (character == '"') {
        if (quoted && i + 1 < line.length && line[i + 1] == '"') {
          current.write('"');
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (character == ',' && !quoted) {
        fields.add(current.toString());
        current.clear();
      } else {
        current.write(character);
      }
    }
    if (quoted)
      throw const FormatException('CSV contains an unterminated field.');
    fields.add(current.toString());
    return fields;
  }
}
