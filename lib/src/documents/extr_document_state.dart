import 'extr_document_error.dart';

enum ExtrDocumentStateKind {
  empty,
  loading,
  success,
  error,
  corrupt,
  permissionDenied,
  unsupported,
}

/// Stable, UI-neutral state contract for every document import path.
final class ExtrDocumentState {
  const ExtrDocumentState._(this.kind, this.code, this.message);

  const ExtrDocumentState.empty()
    : this._(ExtrDocumentStateKind.empty, null, null);
  const ExtrDocumentState.loading()
    : this._(ExtrDocumentStateKind.loading, null, null);
  const ExtrDocumentState.success()
    : this._(ExtrDocumentStateKind.success, null, null);

  factory ExtrDocumentState.failure(ExtrDocumentException error) {
    final kind = switch (error.code) {
      'DOCUMENT_CHECKSUM_MISMATCH' ||
      'DOCUMENT_SNAPSHOT_INVALID' => ExtrDocumentStateKind.corrupt,
      'DOCUMENT_PERMISSION_DENIED' => ExtrDocumentStateKind.permissionDenied,
      'PDF_NATIVE_UNAVAILABLE' ||
      'PDF_UNSUPPORTED_ATTACHMENT' => ExtrDocumentStateKind.unsupported,
      _ => ExtrDocumentStateKind.error,
    };
    return ExtrDocumentState._(kind, error.code, error.message);
  }

  final ExtrDocumentStateKind kind;
  final String? code;
  final String? message;

  bool get isTerminal => kind != ExtrDocumentStateKind.loading;
}
