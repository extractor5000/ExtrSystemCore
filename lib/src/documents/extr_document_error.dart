/// Stable, machine-readable errors for Document Engine operations.
final class ExtrDocumentException extends FormatException {
  const ExtrDocumentException(this.code, String message) : super(message);

  final String code;

  @override
  String toString() => '[$code] $message';
}
