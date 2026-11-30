import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage abstraction used by the security engine.
///
/// Keeping this interface small lets standalone applications use the same
/// security implementation while tests use an in-memory store.
abstract interface class ExtrKeyStore {
  Future<Uint8List?> read(String name);

  Future<void> write(String name, Uint8List value);

  Future<void> delete(String name);
}

/// Platform-backed key store. Values are held by the platform secure storage
/// implementation and are never written to a shared/public application folder.
final class SecureExtrKeyStore implements ExtrKeyStore {
  SecureExtrKeyStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<Uint8List?> read(String name) async {
    final encoded = await _storage.read(key: name);
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return Uint8List.fromList(base64Decode(encoded));
    } on FormatException {
      throw const ExtrKeyStoreException('A stored key is not valid base64.');
    }
  }

  @override
  Future<void> write(String name, Uint8List value) {
    return _storage.write(key: name, value: base64Encode(value));
  }

  @override
  Future<void> delete(String name) => _storage.delete(key: name);
}

/// Deterministic test store. It is not intended for production use.
final class MemoryExtrKeyStore implements ExtrKeyStore {
  final Map<String, Uint8List> _values = <String, Uint8List>{};

  @override
  Future<Uint8List?> read(String name) async {
    final value = _values[name];
    return value == null ? null : Uint8List.fromList(value);
  }

  @override
  Future<void> write(String name, Uint8List value) async {
    _values[name] = Uint8List.fromList(value);
  }

  @override
  Future<void> delete(String name) async {
    _values.remove(name);
  }
}

final class ExtrKeyStoreException implements Exception {
  const ExtrKeyStoreException(this.message);

  final String message;

  @override
  String toString() => 'ExtrKeyStoreException: $message';
}
