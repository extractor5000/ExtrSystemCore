import 'dart:convert';
import 'dart:typed_data';

import '../archive/extr_archive.dart';
import '../documents/extr_input_policy.dart';

final class ExtrBackup {
  static const formatVersion = 1;

  static Uint8List create({
    required String moduleId,
    required Map<String, Uint8List> files,
    DateTime? expiresAt,
  }) => ExtrArchive.create(
    report: Uint8List(0),
    files: files,
    metadata: {
      'kind': 'extr-backup',
      'moduleId': moduleId,
      'formatVersion': formatVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      if (expiresAt != null) 'expiresAt': expiresAt.toUtc().toIso8601String(),
    },
  );

  static Map<String, Uint8List> restore(Uint8List bytes, {String? moduleId}) {
    ExtrInputPolicy.validateBytes(bytes, label: 'An ExtrSystem backup');
    final metadata = ExtrArchive.readMetadata(bytes);
    if (metadata['kind'] != 'extr-backup') {
      throw const FormatException('The archive is not an ExtrSystem backup.');
    }
    if (metadata['formatVersion'] != formatVersion ||
        metadata['createdAt'] is! String) {
      throw const FormatException('The backup format version is unsupported.');
    }
    final expiresAt = metadata['expiresAt'];
    if (expiresAt != null &&
        (expiresAt is! String ||
            DateTime.tryParse(expiresAt)?.isBefore(DateTime.now().toUtc()) !=
                false)) {
      throw const FormatException('The backup expiration metadata is invalid.');
    }
    if (moduleId != null && metadata['moduleId'] != moduleId) {
      throw const FormatException('The backup belongs to another module.');
    }
    return ExtrArchive.extractAndVerify(bytes);
  }

  /// Restores only the requested files after verifying the complete backup.
  ///
  /// This is deliberately a pure selection operation: it never mutates module
  /// state and rejects missing or unsafe paths so callers can apply the result
  /// atomically.
  static Map<String, Uint8List> restoreSelected(
    Uint8List bytes,
    Iterable<String> paths, {
    String? moduleId,
  }) {
    final files = restore(bytes, moduleId: moduleId);
    final requested = paths.toSet();
    for (final path in requested) {
      if (path.isEmpty || path.startsWith('/') || path.contains('..')) {
        throw FormatException('The backup path is unsafe: $path');
      }
      if (!files.containsKey(path)) {
        throw FormatException('The backup file is missing: $path');
      }
    }
    return <String, Uint8List>{
      for (final path in requested) path: files[path]!,
    };
  }

  static Map<String, Object?> metadata(String moduleId) => {
    'kind': 'extr-backup',
    'moduleId': moduleId,
    'formatVersion': formatVersion,
    'encoding': utf8.name,
  };
}
