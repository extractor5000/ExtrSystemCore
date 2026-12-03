import 'dart:typed_data';

import 'extr_document.dart';
import 'extr_document_layout.dart';
import 'extr_image_pipeline.dart';
import 'extr_input_policy.dart';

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
}
