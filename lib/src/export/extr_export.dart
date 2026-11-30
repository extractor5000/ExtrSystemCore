import 'dart:convert';
import 'dart:typed_data';

import '../archive/extr_archive.dart';

/// Common export primitives. Modules decide which formats are relevant to
/// their domain, while the byte-level format stays consistent.
abstract final class ExtrExport {
  static Uint8List text(String value) => Uint8List.fromList(utf8.encode(value));

  static Uint8List json(Object value) => text(jsonEncode(value));

  static Uint8List csv(Iterable<Iterable<Object?>> rows) {
    String escape(Object? value) {
      final raw = '$value';
      return raw.contains(RegExp(r'[",\n\r]'))
          ? '"${raw.replaceAll('"', '""')}"'
          : raw;
    }

    return text(rows.map((row) => row.map(escape).join(',')).join('\r\n'));
  }

  static Uint8List zip({
    required Uint8List report,
    required Map<String, Uint8List> files,
    Map<String, Object?> metadata = const {},
  }) => ExtrArchive.create(report: report, files: files, metadata: metadata);
}
