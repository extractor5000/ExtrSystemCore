import 'dart:io';

import '../integrity/sha256_integrity.dart';

final class ExtrDiagnosticEntry {
  const ExtrDiagnosticEntry(this.key, this.value);
  final String key;
  final String value;
}

final class ExtrDiagnostics {
  const ExtrDiagnostics({
    required this.moduleId,
    required this.version,
    required this.entries,
  });

  final String moduleId;
  final String version;
  final List<ExtrDiagnosticEntry> entries;

  factory ExtrDiagnostics.collect({
    required String moduleId,
    required String version,
    Iterable<ExtrDiagnosticEntry> entries = const [],
  }) {
    final allEntries = [
      ExtrDiagnosticEntry('platform', Platform.operatingSystem),
      ...entries,
    ];
    return ExtrDiagnostics(
      moduleId: moduleId,
      version: version,
      entries: [
        for (final entry in allEntries)
          ExtrDiagnosticEntry(entry.key, _redact(entry.key, entry.value)),
      ],
    );
  }

  Map<String, Object?> toJson() => {
    'moduleId': moduleId,
    'version': version,
    'entries': {for (final entry in entries) entry.key: entry.value},
    'checksum': ExtrSha256.text(
      '$moduleId|$version|${entries.map((entry) => '${entry.key}=${entry.value}').join(';')}',
    ),
  };

  static String _redact(String key, String value) {
    final normalized = key.toLowerCase();
    const sensitiveWords = [
      'password',
      'passwd',
      'secret',
      'token',
      'key',
      'credential',
    ];
    if (sensitiveWords.any(normalized.contains)) return '[REDACTED]';
    return value;
  }
}
