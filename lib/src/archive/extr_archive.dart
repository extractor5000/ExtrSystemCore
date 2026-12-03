import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../integrity/sha256_integrity.dart';
import '../documents/extr_input_policy.dart';

final class ExtrArchive {
  static Uint8List create({
    required Uint8List report,
    required Map<String, Uint8List> files,
    Map<String, Object?> metadata = const {},
  }) {
    final archive = Archive();
    archive.addFile(ArchiveFile('report.pdf', report.length, report));
    final checksums = <String, String>{'report.pdf': ExtrSha256.bytes(report)};
    for (final entry in files.entries) {
      _validatePath(entry.key);
      archive.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
      checksums[entry.key] = ExtrSha256.bytes(entry.value);
    }
    final manifest = <String, Object?>{
      'version': 1,
      'format': 'extr-archive',
      'metadata': metadata,
      'checksums': checksums,
    };
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(manifest)));
    archive.addFile(ArchiveFile('manifest.json', bytes.length, bytes));
    final checksumLines = checksums.entries
        .map((entry) => '${entry.value}  ${entry.key}')
        .join('\n');
    final checksumBytes = Uint8List.fromList(utf8.encode('$checksumLines\n'));
    archive.addFile(
      ArchiveFile('checksums.sha256', checksumBytes.length, checksumBytes),
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  static Map<String, Object?> readMetadata(Uint8List bytes) {
    ExtrInputPolicy.validateBytes(bytes, label: 'Az archívum-import');
    final decoded = ZipDecoder().decodeBytes(bytes);
    final manifestFile = decoded.findFile('manifest.json');
    if (manifestFile == null) {
      throw const FormatException('Archive manifest is missing.');
    }
    final manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>));
    if (manifest is! Map || manifest['metadata'] is! Map) {
      throw const FormatException('Archive manifest metadata is invalid.');
    }
    return Map<String, Object?>.from(manifest['metadata'] as Map);
  }

  static Map<String, Uint8List> extractAndVerify(Uint8List bytes) {
    ExtrInputPolicy.validateBytes(bytes, label: 'Az archívum-import');
    final decoded = ZipDecoder().decodeBytes(bytes);
    final manifestFile = decoded.findFile('manifest.json');
    if (manifestFile == null) {
      throw const FormatException('Archive manifest is missing.');
    }
    final checksumFile = decoded.findFile('checksums.sha256');
    if (checksumFile == null) {
      throw const FormatException('Archive checksum list is missing.');
    }
    final manifest = jsonDecode(utf8.decode(manifestFile.content as List<int>));
    if (manifest is! Map || manifest['checksums'] is! Map) {
      throw const FormatException('Archive manifest is invalid.');
    }
    final checksums = Map<String, Object?>.from(manifest['checksums'] as Map);
    final expectedChecksumList = checksums.entries
        .map((entry) => '${entry.value}  ${entry.key}')
        .join('\n');
    final actualChecksumList = utf8
        .decode(checksumFile.content as List<int>)
        .trim();
    if (actualChecksumList != expectedChecksumList) {
      throw const FormatException(
        'Archive checksum list does not match the manifest.',
      );
    }
    final result = <String, Uint8List>{};
    for (final entry in checksums.entries) {
      _validatePath(entry.key);
      final file = decoded.findFile(entry.key);
      if (file == null) {
        throw FormatException('Archive file is missing: ${entry.key}');
      }
      final value = Uint8List.fromList(file.content as List<int>);
      if (ExtrSha256.bytes(value) != '${entry.value}') {
        throw FormatException('Archive integrity check failed: ${entry.key}');
      }
      result[entry.key] = value;
    }
    return result;
  }

  static void _validatePath(String path) {
    if (path.trim().isEmpty ||
        path.startsWith('/') ||
        path.startsWith('\\') ||
        path.contains(':') ||
        path.split('/').contains('..') ||
        path.split('\\').contains('..')) {
      throw FormatException('Archive path is unsafe: $path');
    }
  }
}
