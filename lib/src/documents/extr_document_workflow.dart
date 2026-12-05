import 'dart:convert';
import 'dart:typed_data';

import 'extr_document.dart';
import 'extr_document_layout.dart';
import 'extr_image_pipeline.dart';
import 'extr_input_policy.dart';
import '../integrity/sha256_integrity.dart';
import 'extr_document_error.dart';
import '../pdf/extr_pdf_page_import.dart';

enum ExtrDocumentInputSource { file, gallery, camera, clipboard }

final class ExtrDocumentWorkflowResult {
  const ExtrDocumentWorkflowResult({
    required this.document,
    required this.source,
    required this.attachments,
    required this.summary,
  });

  final ExtrDocumentRecord document;
  final ExtrDocumentInputSource source;
  final List<ExtrAttachment> attachments;
  final ExtrAttachmentSummary summary;

  Uint8List toBytes() => Uint8List.fromList(
    utf8.encode(jsonEncode(ExtrDocumentWorkflow._encode(this))),
  );

  static ExtrDocumentWorkflowResult fromBytes(Uint8List bytes) {
    try {
      final value = jsonDecode(utf8.decode(bytes, allowMalformed: false));
      if (value is! Map<String, dynamic>) throw const FormatException();
      return ExtrDocumentWorkflow._decode(value);
    } on ExtrDocumentException {
      rethrow;
    } catch (_) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'A dokumentum mentési állapota nem olvasható.',
      );
    }
  }
}

/// Shared import, image-normalization, pagination and attachment-summary flow.
/// Native camera and PDF parser integrations remain outside Core.
abstract final class ExtrDocumentWorkflow {
  static ExtrDocumentWorkflowResult importText({
    required String id,
    required String fileName,
    required Uint8List bytes,
    required ExtrDocumentInputSource source,
    Iterable<ExtrAttachment> attachments = const <ExtrAttachment>[],
    int linesPerPage = 48,
  }) {
    ExtrInputPolicy.validateBytes(bytes, label: 'A dokumentum');
    final document = ExtrDocumentRecord(
      id: id,
      fileName: fileName,
      original: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.original,
        bytes: bytes,
      ),
    );
    final laidOut = ExtrDocumentLayout.paginateText(
      document,
      linesPerPage: linesPerPage,
    );
    return _result(laidOut, source, attachments);
  }

  static ExtrDocumentWorkflowResult importImage({
    required String id,
    required String fileName,
    required Uint8List bytes,
    required ExtrDocumentInputSource source,
    Iterable<ExtrAttachment> attachments = const <ExtrAttachment>[],
    int maxWidth = 2400,
    int quality = 90,
  }) {
    ExtrInputPolicy.validateBytes(bytes, label: 'A képbemenet');
    final display = ExtrImagePipeline.normalize(
      bytes,
      maxWidth: maxWidth,
      quality: quality,
    );
    final document = ExtrDocumentRecord(
      id: id,
      fileName: fileName,
      original: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.original,
        bytes: bytes,
      ),
      display: display,
      parts: const <ExtrDocumentPart>[
        ExtrDocumentPart(index: 1, total: 1, label: '1 / 1'),
      ],
    );
    return _result(document, source, attachments);
  }

  /// Imports a PDF without rasterizing it. Native page metadata is optional
  /// while the platform runtime is unavailable; original bytes are preserved.
  static Future<ExtrDocumentWorkflowResult> importPdf({
    required String id,
    required String fileName,
    required Uint8List bytes,
    required ExtrDocumentInputSource source,
    Iterable<ExtrAttachment> attachments = const <ExtrAttachment>[],
  }) async {
    ExtrInputPolicy.validateBytes(bytes, label: 'A PDF-dokumentum');
    final pageCount = await ExtrPdfPageImport.pageCountIfAvailable(bytes);
    final document = ExtrDocumentRecord(
      id: id,
      fileName: fileName,
      original: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.original,
        bytes: bytes,
      ),
      parts: pageCount == null
          ? const <ExtrDocumentPart>[]
          : [
              for (var index = 1; index <= pageCount; index++)
                ExtrDocumentPart(
                  index: index,
                  total: pageCount,
                  label: '$index / $pageCount',
                ),
            ],
    );
    return _result(document, source, attachments);
  }

  static ExtrDocumentWorkflowResult _result(
    ExtrDocumentRecord document,
    ExtrDocumentInputSource source,
    Iterable<ExtrAttachment> attachments,
  ) {
    final items = List<ExtrAttachment>.unmodifiable(attachments);
    return ExtrDocumentWorkflowResult(
      document: document,
      source: source,
      attachments: items,
      summary: ExtrAttachmentSummary.from(items),
    );
  }

  static Map<String, Object?> _encode(ExtrDocumentWorkflowResult result) => {
    'version': 1,
    'source': result.source.name,
    'document': {
      'id': result.document.id,
      'fileName': result.document.fileName,
      'original': _variant(result.document.original),
      'display': result.document.display == null
          ? null
          : _variant(result.document.display!),
      'corrected': result.document.corrected == null
          ? null
          : _variant(result.document.corrected!),
      'pdfExport': result.document.pdfExport == null
          ? null
          : _variant(result.document.pdfExport!),
      'ocr': result.document.ocr == null
          ? null
          : _variant(result.document.ocr!),
      'parts': [
        for (final part in result.document.parts)
          {'index': part.index, 'total': part.total, 'label': part.label},
      ],
    },
    'attachments': [
      for (final item in result.attachments)
        {
          'id': item.id,
          'fileName': item.fileName,
          'kind': item.kind.name,
          'bytes': base64Encode(item.bytes),
          'checksum': item.checksum,
          'nativePdfPageCount': item.nativePdfPageCount,
          'splitParts': [
            for (final part in item.splitParts)
              {'index': part.index, 'total': part.total, 'label': part.label},
          ],
        },
    ],
  };

  static Map<String, Object?> _variant(ExtrDocumentVariant variant) => {
    'kind': variant.kind.name,
    'bytes': base64Encode(variant.bytes),
    'checksum': variant.checksum,
  };

  static ExtrDocumentWorkflowResult _decode(Map<String, dynamic> value) {
    if (value['version'] != 1 || value['document'] is! Map<String, dynamic>) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Ismeretlen dokumentum-mentési verzió.',
      );
    }
    final documentValue = value['document'] as Map<String, dynamic>;
    final original = _decodeVariant(documentValue['original']);
    final displayValue = documentValue['display'];
    final correctedValue = documentValue['corrected'];
    final pdfExportValue = documentValue['pdfExport'];
    final ocrValue = documentValue['ocr'];
    final partsValue = documentValue['parts'];
    if (documentValue['id'] is! String ||
        documentValue['fileName'] is! String ||
        (displayValue != null && displayValue is! Map<String, dynamic>) ||
        (correctedValue != null && correctedValue is! Map<String, dynamic>) ||
        (pdfExportValue != null && pdfExportValue is! Map<String, dynamic>) ||
        (ocrValue != null && ocrValue is! Map<String, dynamic>) ||
        partsValue is! List) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hiányos dokumentum-mentési állapot.',
      );
    }
    final document = ExtrDocumentRecord(
      id: documentValue['id'] as String,
      fileName: documentValue['fileName'] as String,
      original: original,
      display: displayValue == null
          ? null
          : _decodeVariant(displayValue as Map<String, dynamic>),
      corrected: correctedValue == null
          ? null
          : _decodeVariant(correctedValue as Map<String, dynamic>),
      pdfExport: pdfExportValue == null
          ? null
          : _decodeVariant(pdfExportValue as Map<String, dynamic>),
      ocr: ocrValue == null
          ? null
          : _decodeVariant(ocrValue as Map<String, dynamic>),
      parts: [
        for (final item in partsValue)
          ExtrDocumentPart(
            index: (item as Map<String, dynamic>)['index'] as int,
            total: item['total'] as int,
            label: item['label'] as String,
          ),
      ],
    );
    final attachmentValues = value['attachments'];
    if (attachmentValues is! List || value['source'] is! String) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hiányos melléklet-mentési állapot.',
      );
    }
    final source = ExtrDocumentInputSource.values.byName(
      value['source'] as String,
    );
    final attachments = [
      for (final raw in attachmentValues)
        _decodeAttachment(raw as Map<String, dynamic>),
    ];
    return _result(document, source, attachments);
  }

  static ExtrDocumentVariant _decodeVariant(Object? raw) {
    if (raw is! Map<String, dynamic> ||
        raw['kind'] is! String ||
        raw['bytes'] is! String ||
        raw['checksum'] is! String) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hiányos dokumentumváltozat.',
      );
    }
    final bytes = Uint8List.fromList(base64Decode(raw['bytes'] as String));
    final checksum = ExtrSha256.bytes(bytes);
    if (checksum != raw['checksum']) {
      throw const ExtrDocumentException(
        'DOCUMENT_CHECKSUM_MISMATCH',
        'A dokumentumváltozat checksumja nem egyezik.',
      );
    }
    return ExtrDocumentVariant(
      kind: ExtrDocumentVariantKind.values.byName(raw['kind'] as String),
      bytes: bytes,
    );
  }

  static ExtrAttachment _decodeAttachment(Map<String, dynamic> raw) {
    if (raw['id'] is! String ||
        raw['fileName'] is! String ||
        raw['kind'] is! String ||
        raw['bytes'] is! String ||
        raw['checksum'] is! String) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hiányos melléklet-mentési állapot.',
      );
    }
    final bytes = Uint8List.fromList(base64Decode(raw['bytes'] as String));
    if (ExtrSha256.bytes(bytes) != raw['checksum']) {
      throw const ExtrDocumentException(
        'DOCUMENT_CHECKSUM_MISMATCH',
        'A melléklet checksumja nem egyezik.',
      );
    }
    final splitParts = raw['splitParts'];
    if (splitParts != null && splitParts is! List) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hibás melléklet-tördelési állapot.',
      );
    }
    final nativePageCount = raw['nativePdfPageCount'];
    if (nativePageCount != null &&
        (nativePageCount is! int || nativePageCount < 1)) {
      throw const ExtrDocumentException(
        'DOCUMENT_SNAPSHOT_INVALID',
        'Hibás natív PDF-oldalszám-metaadat.',
      );
    }
    final parts = <ExtrDocumentPart>[];
    if (splitParts is List) {
      for (final item in splitParts) {
        if (item is! Map ||
            item['index'] is! int ||
            item['total'] is! int ||
            item['label'] is! String ||
            (item['index'] as int) < 1 ||
            (item['total'] as int) < (item['index'] as int)) {
          throw const ExtrDocumentException(
            'DOCUMENT_SNAPSHOT_INVALID',
            'Hibás melléklet-tördelési állapot.',
          );
        }
        parts.add(
          ExtrDocumentPart(
            index: item['index'] as int,
            total: item['total'] as int,
            label: item['label'] as String,
          ),
        );
      }
    }
    return ExtrAttachment(
      id: raw['id'] as String,
      fileName: raw['fileName'] as String,
      bytes: bytes,
      kind: ExtrAttachmentKind.values.byName(raw['kind'] as String),
      nativePdfPageCount: nativePageCount as int?,
      splitParts: parts,
    );
  }
}
