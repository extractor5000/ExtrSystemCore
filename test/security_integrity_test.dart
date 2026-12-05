import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    final box = enc.Encrypter(
      enc.AES(enc.Key(legacyKey), mode: enc.AESMode.gcm),
    );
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

  test('key rotation re-encrypts values and retires the old key', () async {
    final engine = ExtrSecurityEngine(
      moduleId: 'rotation',
      keyStore: MemoryExtrKeyStore(),
    );
    final original = await engine.sealText('rotációs adat');

    final rotated = await engine.rotateKey([
      (name: 'notes', value: Uint8List.fromList(utf8.encode(original))),
    ]);

    expect(rotated, hasLength(1));
    expect(rotated.single.name, 'notes');
    expect(
      await engine.openText(utf8.decode(rotated.single.value)),
      'rotációs adat',
    );
    expect(
      () => engine.openText(original),
      throwsA(isA<ExtrSecurityException>()),
    );
  });

  test(
    'invalid envelopes are rejected instead of treated as plaintext',
    () async {
      final engine = ExtrSecurityEngine(
        moduleId: 'test',
        keyStore: MemoryExtrKeyStore(),
      );

      expect(
        () => engine.openText('EXTR1.invalid'),
        throwsA(isA<ExtrSecurityException>()),
      );
    },
  );

  test('malformed stored keys fail deterministically', () async {
    final store = MemoryExtrKeyStore();
    await store.write(
      'extr_system.security.malformed.v1',
      Uint8List.fromList(List<int>.filled(16, 7)),
    );
    final engine = ExtrSecurityEngine(moduleId: 'malformed', keyStore: store);

    expect(
      () => engine.openText('EXTR2.malformed.1.invalid.invalid'),
      throwsA(isA<ExtrSecurityException>()),
    );
  });

  test(
    'tampered EXTR2 payload is rejected without plaintext fallback',
    () async {
      final engine = ExtrSecurityEngine(
        moduleId: 'tamper',
        keyStore: MemoryExtrKeyStore(),
      );
      final sealed = await engine.sealText('integritás');
      final parts = sealed.split('.');
      final payload = parts[4].isEmpty
          ? 'A'
          : '${parts[4].substring(0, parts[4].length - 1)}A';
      final tampered = [...parts.take(4), payload].join('.');

      await expectLater(
        engine.openText(tampered),
        throwsA(isA<ExtrSecurityException>()),
      );
    },
  );

  test('failed key rotation leaves the original key usable', () async {
    final store = MemoryExtrKeyStore();
    final engine = ExtrSecurityEngine(moduleId: 'atomic', keyStore: store);
    final original = await engine.sealText('megőrzött adat');

    expect(
      () => engine.rotateKey([
        (name: 'valid', value: Uint8List.fromList(utf8.encode(original))),
        (name: 'invalid', value: Uint8List.fromList(utf8.encode('broken'))),
      ]),
      throwsA(isA<ExtrSecurityException>()),
    );
    expect(await engine.openText(original), 'megőrzött adat');
  });

  test('SHA-256 is deterministic', () {
    expect(
      ExtrSha256.text('hello'),
      '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
    );
  });

  test('handoff envelopes detect tampering', () {
    final envelope = ExtrHandoffEnvelope(
      source: 'qretc',
      target: 'nodepad',
      type: 'document',
      payload: {'text': 'Árvíztűrő'},
    );
    expect(
      ExtrHandoffEnvelope.fromBytes(envelope.toBytes()).payload['text'],
      'Árvíztűrő',
    );
    final tampered = Uint8List.fromList(envelope.toBytes())..[20] ^= 1;
    expect(
      () => ExtrHandoffEnvelope.fromBytes(tampered),
      throwsA(isA<FormatException>()),
    );
  });

  test('archive contains report and manifest', () {
    final archive = ExtrArchive.create(
      report: Uint8List.fromList([1, 2, 3]),
      files: {
        'attachments/a.bin': Uint8List.fromList([4, 5]),
      },
    );
    final decoded = ZipDecoder().decodeBytes(archive);
    expect(decoded.findFile('report.pdf'), isNotNull);
    expect(decoded.findFile('manifest.json'), isNotNull);
    expect(decoded.findFile('attachments/a.bin'), isNotNull);
    expect(
      ExtrArchive.extractAndVerify(archive)['attachments/a.bin'],
      orderedEquals([4, 5]),
    );
  });

  test('attachment summary counts split pages separately', () {
    final summary = ExtrAttachmentSummary.from([
      ExtrAttachment(
        id: 'a',
        fileName: 'receipt.jpg',
        bytes: Uint8List.fromList([1]),
        kind: ExtrAttachmentKind.image,
        splitParts: const [
          ExtrDocumentPart(index: 1, total: 2, label: '1 / 2'),
          ExtrDocumentPart(index: 2, total: 2, label: '2 / 2'),
        ],
      ),
    ]);
    expect(summary.originalDocuments, 1);
    expect(summary.splitParts, 2);
    expect(summary.attachmentPages, 2);
  });

  test('diagnostics redact sensitive keys but retain safe values', () {
    final diagnostics = ExtrDiagnostics.collect(
      moduleId: 'test',
      version: 'Pre v1.50.0',
      entries: const [
        ExtrDiagnosticEntry('password', 'do-not-export'),
        ExtrDiagnosticEntry('platformLabel', 'Linux'),
      ],
    );
    final json = diagnostics.toJson();
    final entries = json['entries']! as Map<String, Object?>;
    expect(entries['password'], '[REDACTED]');
    expect(entries['platformLabel'], 'Linux');
    expect(json['checksum'], isNotEmpty);
  });

  test('archive rejects traversal paths before creating output', () {
    expect(
      () => ExtrArchive.create(
        report: Uint8List.fromList([1]),
        files: {
          '../outside.txt': Uint8List.fromList([2]),
        },
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('storage writes atomically and reports unreferenced files', () async {
    final root = await Directory.systemTemp.createTemp('extr-core-storage-');
    addTearDown(() => root.delete(recursive: true));
    final storage = ExtrStorage(moduleId: 'test', root: root);
    await storage.writeAtomic('data/value.txt', [1, 2, 3]);
    final target = await storage.file('data/value.txt');
    final orphan = await storage.file('data/orphan.tmp');
    await orphan.writeAsBytes([9]);

    expect(await target.readAsBytes(), orderedEquals([1, 2, 3]));
    expect(
      (await storage.findOrphans(referencedPaths: const ['data/value.txt']))
          .map((file) => file.path)
          .any((path) => path.endsWith('orphan.tmp')),
      isTrue,
    );
  });

  test('backup restore validates the module identity', () {
    final backup = ExtrBackup.create(
      moduleId: 'calendar',
      files: {
        'events.json': Uint8List.fromList([1, 2]),
      },
    );
    expect(ExtrBackup.metadata('calendar')['kind'], 'extr-backup');
    expect(ExtrBackup.metadata('calendar')['formatVersion'], 1);
    expect(
      () => ExtrBackup.restore(backup, moduleId: 'notepad'),
      throwsA(isA<FormatException>()),
    );
    expect(
      ExtrBackup.restore(backup, moduleId: 'calendar')['events.json'],
      orderedEquals([1, 2]),
    );
  });

  test('backup restore rejects empty input before archive decoding', () {
    expect(
      () => ExtrBackup.restore(Uint8List(0)),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'backup selective restore verifies and returns only requested files',
    () {
      final backup = ExtrBackup.create(
        moduleId: 'calendar',
        files: {
          'events.json': Uint8List.fromList([1, 2]),
          'metadata.json': Uint8List.fromList([3]),
        },
      );
      final selected = ExtrBackup.restoreSelected(backup, const [
        'events.json',
      ], moduleId: 'calendar');
      expect(selected.keys, ['events.json']);
      expect(selected['events.json'], orderedEquals([1, 2]));
      expect(
        () => ExtrBackup.restoreSelected(backup, const [
          'missing.json',
        ], moduleId: 'calendar'),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test('document variants keep checksums and original identity', () {
    final original = ExtrDocumentVariant(
      kind: ExtrDocumentVariantKind.original,
      bytes: Uint8List.fromList([7, 8, 9]),
    );
    final record = ExtrDocumentRecord(
      id: 'doc-1',
      fileName: 'receipt.png',
      original: original,
      ocr: ExtrDocumentVariant(
        kind: ExtrDocumentVariantKind.ocr,
        bytes: Uint8List.fromList([1, 2]),
      ),
    );
    expect(record.hasOriginal, isTrue);
    expect(record.ocr?.checksum, ExtrSha256.bytes(Uint8List.fromList([1, 2])));
    expect(original.checksum, ExtrSha256.bytes(Uint8List.fromList([7, 8, 9])));
  });

  test('backup restore rejects expired metadata', () {
    final backup = ExtrBackup.create(
      moduleId: 'calendar',
      files: {
        'events.json': Uint8List.fromList([1]),
      },
      expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 1)),
    );
    expect(
      () => ExtrBackup.restore(backup, moduleId: 'calendar'),
      throwsA(isA<FormatException>()),
    );
  });

  test('tampered archive bytes are rejected by verification', () {
    final archive = ExtrArchive.create(
      report: Uint8List.fromList([1, 2, 3]),
      files: {
        'data.txt': Uint8List.fromList([4, 5, 6]),
      },
    );
    final tampered = Uint8List.fromList(archive);
    tampered[tampered.length ~/ 2] ^= 1;
    expect(
      () => ExtrArchive.extractAndVerify(tampered),
      throwsA(anyOf(isA<FormatException>(), isA<ArchiveException>())),
    );
  });

  test('public UI contract exposes versioned light and dark themes', () {
    final light = ExtrLook.light();
    final dark = ExtrLook.dark();

    expect(light.useMaterial3, isTrue);
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(ExtrLook.garnet, isNot(ExtrLook.cobalt));
  });

  testWidgets('public UI contract renders frame, card and status badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ExtrLook.light(),
        home: ExtrFrame(
          child: ExtrCard(
            padding: const EdgeInsets.all(16),
            child: const ExtrStatusBadge(
              icon: Icons.check,
              label: 'Sikeres',
              color: Colors.green,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(ExtrFrame), findsOneWidget);
    expect(find.byType(ExtrCard), findsOneWidget);
    expect(find.bySemanticsLabel('Sikeres'), findsOneWidget);
  });

  test(
    'shared PDF engine preserves profiles, orientation and pagination',
    () async {
      final lines = [
        'Long PDF content for the shared engine',
        ...List<String>.filled(
          140,
          'Multi-page validation line without attachments.',
        ),
      ];
      final portrait = await ExtrPdfEngine.report(
        title: 'PDF validation',
        moduleId: 'core',
        lines: lines,
        profile: ExtrPdfProfile.standard,
      );
      final landscape = await ExtrPdfEngine.report(
        title: 'PDF validation',
        moduleId: 'core',
        lines: lines,
        profile: ExtrPdfProfile.compact,
        orientation: ExtrPdfOrientation.landscape,
      );
      final portraitText = latin1.decode(portrait, allowInvalid: true);

      expect(latin1.decode(portrait, allowInvalid: true), startsWith('%PDF'));
      expect(latin1.decode(landscape, allowInvalid: true), startsWith('%PDF'));
      expect(portraitText, contains('/Type/Page'));
      expect(
        RegExp(r'/Type/Page\b').allMatches(portraitText).length,
        greaterThan(1),
      );
      expect(landscape.length, isNot(portrait.length));
    },
  );

  test(
    'shared PDF engine embeds the Unicode-capable Core font by default',
    () async {
      final pdf = await ExtrPdfEngine.report(
        title: 'Magyar PDF',
        moduleId: 'core',
        lines: const ['Árvíztűrő tükörfúrógép'],
      );
      final source = latin1.decode(pdf, allowInvalid: true);

      expect(source, contains('/FontFile2'));
      expect(source, contains('/Type/FontDescriptor'));
    },
  );

  test(
    'shared PDF template catalog has a stable contract for every consumer',
    () {
      final templates = ExtrPdfTemplate.values
          .map(ExtrPdfTemplateSpec.forTemplate)
          .toList();
      final ids = templates.map((template) => template.id).toSet();

      expect(templates, hasLength(10));
      expect(ids, hasLength(10));
      expect(
        ids,
        containsAll(<String>[
          'shell-status',
          'sub-vaults',
          'qretc-scan',
          'nodepad-notes',
          'calendar-agenda',
          'calc-report',
          'infonet-report',
          'copy-scratch-archive',
          'feedback-report',
        ]),
      );
    },
  );

  test('consumer PDF templates expose complete visual token sets', () {
    final consumers = ExtrPdfTemplate.values
        .where((template) => template != ExtrPdfTemplate.generic)
        .map(ExtrPdfTemplateSpec.forTemplate)
        .toList(growable: false);

    expect(consumers, hasLength(9));
    expect(
      consumers.every((template) => template.label.trim().isNotEmpty),
      isTrue,
    );
    expect(
      consumers.every((template) => template.accent != template.softFill),
      isTrue,
    );
    expect(
      consumers.map((template) => template.accent.toInt()).toSet(),
      hasLength(9),
    );
    expect(
      consumers.map((template) => template.softFill.toInt()).toSet(),
      hasLength(greaterThanOrEqualTo(8)),
    );
  });
}
