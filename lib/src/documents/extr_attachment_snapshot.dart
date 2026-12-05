import 'dart:convert';
import 'dart:typed_data';

import '../integrity/sha256_integrity.dart';
import 'extr_document.dart';
import 'extr_document_error.dart';

/// Shared, checksum-verified snapshot for standalone attachment stores.
final class ExtrAttachmentSnapshot {
  const ExtrAttachmentSnapshot._();

  static Uint8List encode(Iterable<ExtrAttachment> attachments) {
    final items = attachments.toList(growable: false);
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'version': 1,
          'attachments': [
            for (final item in items)
              {
                'id': item.id,
                'fileName': item.fileName,
                'kind': item.kind.name,
                'bytes': base64Encode(item.bytes),
                'checksum': item.checksum,
                'nativePdfPageCount': item.nativePdfPageCount,
                'splitParts': [
                  for (final part in item.splitParts)
                    {
                      'index': part.index,
                      'total': part.total,
                      'label': part.label,
                    },
                ],
              },
          ],
        }),
      ),
    );
  }

  static List<ExtrAttachment> decode(Uint8List bytes) {
    try {
      final value = jsonDecode(utf8.decode(bytes, allowMalformed: false));
      if (value is! Map<String, dynamic> ||
          value['version'] != 1 ||
          value['attachments'] is! List) {
        throw const FormatException();
      }
      return [
        for (final raw in value['attachments'] as List)
          _decodeAttachment(raw as Map<String, dynamic>),
      ];
    } on ExtrDocumentException {
      rethrow;
    } catch (_) {
      throw const ExtrDocumentException(
        'ATTACHMENT_SNAPSHOT_INVALID',
        'A melléklet snapshot nem olvasható.',
      );
    }
  }

  static ExtrAttachment _decodeAttachment(Map<String, dynamic> raw) {
    if (raw['id'] is! String ||
        raw['fileName'] is! String ||
        raw['kind'] is! String ||
        raw['bytes'] is! String ||
        raw['checksum'] is! String) {
      throw const ExtrDocumentException(
        'ATTACHMENT_SNAPSHOT_INVALID',
        'Hiányos melléklet snapshot.',
      );
    }
    final value = Uint8List.fromList(base64Decode(raw['bytes'] as String));
    if (ExtrSha256.bytes(value) != raw['checksum']) {
      throw const ExtrDocumentException(
        'ATTACHMENT_CHECKSUM_MISMATCH',
        'A melléklet snapshot checksumja nem egyezik.',
      );
    }
    final nativePageCount = raw['nativePdfPageCount'];
    if (nativePageCount != null &&
        (nativePageCount is! int || nativePageCount < 1)) {
      throw const ExtrDocumentException(
        'ATTACHMENT_SNAPSHOT_INVALID',
        'Hibás melléklet oldalszám-metaadat.',
      );
    }
    final splitParts = raw['splitParts'];
    if (splitParts is! List) {
      throw const ExtrDocumentException(
        'ATTACHMENT_SNAPSHOT_INVALID',
        'Hibás melléklet tördelési metaadat.',
      );
    }
    final parts = [
      for (final rawPart in splitParts)
        ExtrDocumentPart(
          index: (rawPart as Map<String, dynamic>)['index'] as int,
          total: rawPart['total'] as int,
          label: rawPart['label'] as String,
        ),
    ];
    return ExtrAttachment(
      id: raw['id'] as String,
      fileName: raw['fileName'] as String,
      bytes: value,
      kind: ExtrAttachmentKind.values.byName(raw['kind'] as String),
      nativePdfPageCount: nativePageCount as int?,
      splitParts: parts,
    );
  }
}
