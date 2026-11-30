import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EXTR2 round-trip uses authenticated encryption', () async {
    final store = MemoryExtrKeyStore();
    final engine = ExtrSecurityEngine(moduleId: 'test', keyStore: store);
    const plain = 'Árvíztűrő tükörfúrógép';

    final sealed = await engine.sealText(plain);

    expect(sealed, startsWith('EXTR2.test.1.'));
    expect(await engine.openText(sealed), plain);
  });

  test('legacy EXTR1 data remains readable during migration', () async {
    final store = MemoryExtrKeyStore();
    final legacyKey = Uint8List.fromList(List<int>.generate(32, (i) => i));
    final iv = enc.IV.fromSecureRandom(12);
    final box = enc.Encrypter(enc.AES(enc.Key(legacyKey), mode: enc.AESMode.gcm));
    final encrypted =
        'EXTR1.${iv.base64}.${box.encrypt('legacy compatible', iv: iv).base64}';
    final migrated = ExtrSecurityEngine(
      moduleId: 'legacy',
      keyStore: store,
      legacyKeyLoader: (_) async => legacyKey,
    );

    expect(await migrated.openText(encrypted), 'legacy compatible');
    expect(await store.read('extr_system.security.legacy.v1'), legacyKey);
  });

  test('invalid envelopes are rejected instead of treated as plaintext', () async {
    final engine = ExtrSecurityEngine(
      moduleId: 'test',
      keyStore: MemoryExtrKeyStore(),
    );

    expect(
      () => engine.openText('EXTR1.invalid'),
      throwsA(isA<ExtrSecurityException>()),
    );
  });

  test('SHA-256 is deterministic', () {
    expect(
      ExtrSha256.text('hello'),
      '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    );
  });
}
