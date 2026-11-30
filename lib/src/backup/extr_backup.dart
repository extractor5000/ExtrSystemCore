import 'dart:convert';
import 'dart:typed_data';

import '../archive/extr_archive.dart';

final class ExtrBackup {
  static Uint8List create({
    required String moduleId,
    required Map<String, Uint8List> files,
  }) => ExtrArchive.create(
    report: Uint8List(0),
    files: files,
    metadata: {
      'kind': 'extr-backup',
      'moduleId': moduleId,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    },
  );

  static Map<String, Uint8List> restore(Uint8List bytes, {String? moduleId}) {
    final metadata = ExtrArchive.readMetadata(bytes);
    if (metadata['kind'] != 'extr-backup') {
      throw const FormatException('The archive is not an ExtrSystem backup.');
    }
    if (moduleId != null && metadata['moduleId'] != moduleId) {
      throw const FormatException('The backup belongs to another module.');
    }
    return ExtrArchive.extractAndVerify(bytes);
  }

  static Map<String, Object?> metadata(String moduleId) => {
    'kind': 'extr-backup',
    'moduleId': moduleId,
    'formatVersion': 1,
    'encoding': utf8.name,
  };
}
