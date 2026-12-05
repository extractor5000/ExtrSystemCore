import 'dart:typed_data';

import '../integrity/sha256_integrity.dart';

enum ExtrAttachmentKind { image, pdf, document, other }

enum ExtrDocumentVariantKind { original, display, corrected, pdfExport, ocr }

final class ExtrDocumentVariant {
  ExtrDocumentVariant({required this.kind, required this.bytes})
    : checksum = ExtrSha256.bytes(bytes);

  final ExtrDocumentVariantKind kind;
  final Uint8List bytes;
  final String checksum;
}

/// Immutable document record that keeps the imported original separate from
/// every derived representation.
final class ExtrDocumentRecord {
  const ExtrDocumentRecord({
    required this.id,
    required this.fileName,
    required this.original,
    this.display,
    this.corrected,
    this.pdfExport,
    this.ocr,
    this.parts = const <ExtrDocumentPart>[],
  });

  final String id;
  final String fileName;
  final ExtrDocumentVariant original;
  final ExtrDocumentVariant? display;
  final ExtrDocumentVariant? corrected;
  final ExtrDocumentVariant? pdfExport;
  final ExtrDocumentVariant? ocr;
  final List<ExtrDocumentPart> parts;

  bool get isSplit => parts.isNotEmpty;
  bool get hasOriginal => original.kind == ExtrDocumentVariantKind.original;
}

final class ExtrAttachment {
  ExtrAttachment({
    required this.id,
    required this.fileName,
    required this.bytes,
    required this.kind,
    this.splitParts = const <ExtrDocumentPart>[],
    this.nativePdfPageCount,
  }) : checksum = ExtrSha256.bytes(bytes);

  final String id;
  final String fileName;
  final Uint8List bytes;
  final ExtrAttachmentKind kind;
  final String checksum;
  final List<ExtrDocumentPart> splitParts;
  final int? nativePdfPageCount;

  bool get isSplit => splitParts.isNotEmpty;
  int get pdfPageCount =>
      isSplit ? splitParts.length : (nativePdfPageCount ?? 1);
}

final class ExtrDocumentPart {
  const ExtrDocumentPart({
    required this.index,
    required this.total,
    required this.label,
  });

  final int index;
  final int total;
  final String label;
}

final class ExtrAttachmentSummary {
  const ExtrAttachmentSummary({
    required this.originalDocuments,
    required this.images,
    required this.pdfs,
    required this.other,
    required this.splitDocuments,
    required this.splitParts,
    required this.attachmentPages,
    required this.missing,
  });

  factory ExtrAttachmentSummary.from(Iterable<ExtrAttachment> attachments) {
    final items = attachments.toList(growable: false);
    return ExtrAttachmentSummary(
      originalDocuments: items.length,
      images: items
          .where((item) => item.kind == ExtrAttachmentKind.image)
          .length,
      pdfs: items.where((item) => item.kind == ExtrAttachmentKind.pdf).length,
      other: items
          .where(
            (item) =>
                item.kind == ExtrAttachmentKind.other ||
                item.kind == ExtrAttachmentKind.document,
          )
          .length,
      splitDocuments: items.where((item) => item.isSplit).length,
      splitParts: items.fold(
        0,
        (sum, item) => sum + (item.isSplit ? item.splitParts.length : 0),
      ),
      attachmentPages: items.fold(
        0,
        (sum, item) =>
            sum +
            (item.kind == ExtrAttachmentKind.pdf &&
                    item.nativePdfPageCount == null &&
                    !item.isSplit
                ? 0
                : item.pdfPageCount),
      ),
      missing: items
          .where(
            (item) =>
                item.kind == ExtrAttachmentKind.pdf &&
                item.nativePdfPageCount == null &&
                !item.isSplit,
          )
          .length,
    );
  }

  final int originalDocuments;
  final int images;
  final int pdfs;
  final int other;
  final int splitDocuments;
  final int splitParts;
  final int attachmentPages;
  final int missing;
}
