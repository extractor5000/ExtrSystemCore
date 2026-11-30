import 'dart:convert';
import 'dart:typed_data';

import '../integrity/sha256_integrity.dart';

final class ExtrHandoffEnvelope {
  const ExtrHandoffEnvelope({
    required this.source,
    required this.target,
    required this.type,
    required this.payload,
    this.version = 1,
  });

  final String source;
  final String target;
  final String type;
  final Map<String, Object?> payload;
  final int version;

  Map<String, Object?> toJson() {
    final body = <String, Object?>{
      'version': version,
      'source': source,
      'target': target,
      'type': type,
      'payload': payload,
    };
    return {...body, 'sha256': ExtrSha256.text(jsonEncode(body))};
  }

  Uint8List toBytes() => Uint8List.fromList(utf8.encode(jsonEncode(toJson())));

  factory ExtrHandoffEnvelope.fromBytes(Uint8List bytes) {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is! Map)
      throw const FormatException('Invalid handoff envelope.');
    final map = Map<String, Object?>.from(decoded);
    final checksum = map.remove('sha256');
    final expected = ExtrSha256.text(jsonEncode(map));
    if (checksum != expected)
      throw const FormatException('Handoff integrity check failed.');
    return ExtrHandoffEnvelope(
      source: '${map['source']}',
      target: '${map['target']}',
      type: '${map['type']}',
      version: (map['version'] as num?)?.toInt() ?? 0,
      payload: Map<String, Object?>.from(map['payload'] as Map),
    );
  }
}
