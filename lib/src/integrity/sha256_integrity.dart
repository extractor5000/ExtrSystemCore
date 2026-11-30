import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// SHA-256 helpers for files, attachments, exports and archive manifests.
abstract final class ExtrSha256 {
  static String bytes(Uint8List value) => sha256.convert(value).toString();

  static String text(String value) =>
      sha256.convert(utf8.encode(value)).toString();

  static Future<String> file(File file) async {
    final sink = _DigestSink();
    final digest = sha256.startChunkedConversion(sink);
    await for (final chunk in file.openRead()) {
      digest.add(chunk);
    }
    digest.close();
    return sink.result.toString();
  }

  static bool matches(Uint8List value, String expected) =>
      _constantTimeEquals(bytes(value), expected.trim().toLowerCase());

  static bool _constantTimeEquals(String left, String right) {
    if (left.length != right.length) return false;
    var difference = 0;
    for (var i = 0; i < left.length; i++) {
      difference |= left.codeUnitAt(i) ^ right.codeUnitAt(i);
    }
    return difference == 0;
  }
}

final class _DigestSink implements Sink<Digest> {
  Digest? _value;

  Digest get result => _value!;

  @override
  void add(Digest data) => _value = data;

  @override
  void close() {}
}
