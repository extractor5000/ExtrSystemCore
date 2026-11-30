import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;

import 'key_store.dart';

/// Versioned AES-256-GCM security engine shared by standalone modules and the
/// Shell. The legacy EXTR1 envelope remains readable for migration.
final class ExtrSecurityEngine {
  ExtrSecurityEngine({
    required this.moduleId,
    ExtrKeyStore? keyStore,
    this.legacyKeyLoader,
  }) : keyStore = keyStore ?? SecureExtrKeyStore();

  static const legacyPrefix = 'EXTR1.';
  static const currentPrefix = 'EXTR2.';
  static const _keyLength = 32;

  final String moduleId;
  final ExtrKeyStore keyStore;

  /// Reads a pre-Core key, if one exists, so EXTR1 data can be migrated
  /// without making the old data inaccessible.
  final Future<Uint8List?> Function(String moduleId)? legacyKeyLoader;

  Uint8List? _key;

  String get _keyName => 'extr_system.security.$moduleId.v1';

  Future<String> sealText(String plain) async {
    final encrypted = await sealBytes(Uint8List.fromList(utf8.encode(plain)));
    return utf8.decode(encrypted);
  }

  Future<String> openText(String stored) async {
    final decrypted = await openBytes(Uint8List.fromList(utf8.encode(stored)));
    return utf8.decode(decrypted);
  }

  Future<Uint8List> sealBytes(Uint8List plaintext) async {
    final key = await _ensureKey();
    final iv = enc.IV.fromSecureRandom(12);
    final encrypted = enc.Encrypter(
      enc.AES(enc.Key(key), mode: enc.AESMode.gcm),
    ).encryptBytes(plaintext, iv: iv);
    return Uint8List.fromList(
      utf8.encode('$currentPrefix$moduleId.1.${iv.base64}.${encrypted.base64}'),
    );
  }

  Future<Uint8List> openBytes(Uint8List stored) async {
    final text = utf8.decode(stored);
    final key = await _ensureKey();
    if (text.startsWith(legacyPrefix)) {
      return _decryptLegacy(text.substring(legacyPrefix.length), key);
    }
    if (!text.startsWith(currentPrefix)) {
      throw const ExtrSecurityException('Unknown encryption envelope.');
    }
    final parts = text.split('.');
    if (parts.length != 5 || parts[1] != moduleId || parts[2] != '1') {
      throw const ExtrSecurityException(
        'Invalid or foreign encryption envelope.',
      );
    }
    try {
      final box = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
      return Uint8List.fromList(
        box.decryptBytes(
          enc.Encrypted.fromBase64(parts[4]),
          iv: enc.IV.fromBase64(parts[3]),
        ),
      );
    } on Object catch (error) {
      throw ExtrSecurityException('Authenticated decryption failed: $error');
    }
  }

  Future<List<({String name, Uint8List value})>> rotateKey(
    Iterable<({String name, Uint8List value})> values,
  ) async {
    await _ensureKey();
    final replacement = enc.Key.fromSecureRandom(_keyLength).bytes;
    final newBox = enc.Encrypter(
      enc.AES(enc.Key(replacement), mode: enc.AESMode.gcm),
    );
    final reencrypted = <({String name, Uint8List value})>[];
    for (final value in values) {
      final plain = await openBytes(value.value);
      final iv = enc.IV.fromSecureRandom(12);
      final encrypted = newBox.encryptBytes(plain, iv: iv);
      reencrypted.add((
        name: value.name,
        value: Uint8List.fromList(
          utf8.encode(
            '$currentPrefix$moduleId.1.${iv.base64}.${encrypted.base64}',
          ),
        ),
      ));
    }
    await keyStore.write(_keyName, Uint8List.fromList(replacement));
    _key = Uint8List.fromList(replacement);
    return reencrypted;
  }

  Future<Uint8List> _ensureKey() async {
    if (_key != null) return _key!;
    final stored = await keyStore.read(_keyName);
    if (stored != null) {
      _key = _validateKey(stored);
      return _key!;
    }
    final legacy = await legacyKeyLoader?.call(moduleId);
    if (legacy != null) {
      _key = _validateKey(legacy);
      await keyStore.write(_keyName, _key!);
      return _key!;
    }
    _key = enc.Key.fromSecureRandom(_keyLength).bytes;
    await keyStore.write(_keyName, _key!);
    return _key!;
  }

  Uint8List _validateKey(Uint8List value) {
    if (value.length != _keyLength) {
      throw const ExtrSecurityException('AES key must be exactly 256 bits.');
    }
    return Uint8List.fromList(value);
  }

  Uint8List _decryptLegacy(String envelope, Uint8List key) {
    final split = envelope.indexOf('.');
    if (split <= 0 || split == envelope.length - 1) {
      throw const ExtrSecurityException('Invalid EXTR1 envelope.');
    }
    try {
      final box = enc.Encrypter(enc.AES(enc.Key(key), mode: enc.AESMode.gcm));
      return Uint8List.fromList(
        box.decryptBytes(
          enc.Encrypted.fromBase64(envelope.substring(split + 1)),
          iv: enc.IV.fromBase64(envelope.substring(0, split)),
        ),
      );
    } on Object catch (error) {
      throw ExtrSecurityException(
        'Legacy authenticated decryption failed: $error',
      );
    }
  }
}

final class ExtrSecurityException implements Exception {
  const ExtrSecurityException(this.message);

  final String message;

  @override
  String toString() => 'ExtrSecurityException: $message';
}
