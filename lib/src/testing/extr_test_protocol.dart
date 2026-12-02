import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../archive/extr_archive.dart';
import '../backup/extr_backup.dart';
import '../diagnostics/extr_diagnostics.dart';
import '../documents/extr_image_pipeline.dart';
import '../export/extr_export.dart';
import '../handoff/extr_handoff.dart';
import '../import/extr_import.dart';
import '../integrity/sha256_integrity.dart';
import '../pdf/extr_pdf_design.dart';
import '../pdf/extr_pdf_engine.dart';
import '../storage/extr_storage.dart';
import '../ui/extr_ui_contract.dart';

/// A Shell és a standalone modulok közös, külső buildből hívható tesztkapuja.
///
/// A protokoll szándékosan UI- és platform-driver-független: a folyamat saját
/// Core/module funkcióit futtatja, majd gépi olvasható JSON riportot ad.
final class ExtrTestCheck {
  const ExtrTestCheck({
    required this.id,
    required this.passed,
    required this.detail,
  });

  final String id;
  final bool passed;
  final String detail;

  Map<String, Object> toJson() => {
    'id': id,
    'state': passed ? 'passed' : 'failed',
    'detail': detail,
  };
}

final class ExtrTestReport {
  const ExtrTestReport({
    required this.protocolVersion,
    required this.moduleId,
    required this.version,
    required this.checks,
    this.uiContract = ExtrUiContract.current,
    this.coreVersion = ExtrUiContract.coreVersion,
  });

  final int protocolVersion;
  final String moduleId;
  final String version;
  final List<ExtrTestCheck> checks;
  final String uiContract;
  final String coreVersion;

  bool get passed => checks.every((check) => check.passed);

  Map<String, Object> toJson() => {
    'protocolVersion': protocolVersion,
    'moduleId': moduleId,
    'version': version,
    'uiContract': uiContract,
    'coreVersion': coreVersion,
    'passed': passed,
    'checks': [for (final check in checks) check.toJson()],
  };

  String encodeJson() => jsonEncode(toJson());

  String summary() =>
      '$moduleId $version (Core $coreVersion): ${passed ? 'PASSED' : 'FAILED'} '
      '(${checks.where((check) => check.passed).length}/${checks.length})';
}

abstract final class ExtrTestProtocol {
  static const protocolVersion = 1;

  static bool requested(Iterable<String> args) =>
      args.any((arg) => arg == '--extr-test');

  static bool jsonRequested(Iterable<String> args) =>
      args.any((arg) => arg == '--json');

  static Future<void> runCli({
    required Iterable<String> args,
    required String moduleId,
    required String version,
    Future<String?> Function()? moduleProbe,
    String uiContract = ExtrUiContract.current,
    String coreVersion = ExtrUiContract.coreVersion,
  }) async {
    final report = await runCore(
      moduleId: moduleId,
      version: version,
      moduleProbe: moduleProbe,
      uiContract: uiContract,
      coreVersion: coreVersion,
    );
    stdout.writeln(
      jsonRequested(args) ? report.encodeJson() : report.summary(),
    );
    exitCode = report.passed ? 0 : 1;
  }

  static Future<ExtrTestReport> runCore({
    required String moduleId,
    required String version,
    Future<String?> Function()? moduleProbe,
    bool includeStorage = true,
    String uiContract = ExtrUiContract.current,
    String coreVersion = ExtrUiContract.coreVersion,
  }) async {
    final checks = <ExtrTestCheck>[
      await _check('core.diagnostics', () {
        final diagnostics = ExtrDiagnostics.collect(
          moduleId: moduleId,
          version: version,
        );
        if (diagnostics.toJson()['checksum'] == null) {
          throw StateError('Hiányzik a diagnosztikai checksum.');
        }
        return 'diagnosztikai checksum rendben';
      }),
      await _check('core.integrity', () {
        final bytes = Uint8List.fromList(utf8.encode('$moduleId|$version'));
        final checksum = ExtrSha256.bytes(bytes);
        if (!ExtrSha256.matches(bytes, checksum)) {
          throw StateError('SHA-256 visszaellenőrzés sikertelen.');
        }
        return 'SHA-256 round-trip rendben';
      }),
      await _check('core.archive-backup', () {
        final payload = Uint8List.fromList(utf8.encode('$moduleId|backup'));
        final backup = ExtrBackup.create(
          moduleId: moduleId,
          files: {'runs/payload.txt': payload},
        );
        final restored = ExtrBackup.restore(backup, moduleId: moduleId);
        if (!ExtrSha256.matches(
          restored['runs/payload.txt']!,
          ExtrSha256.bytes(payload),
        )) {
          throw StateError('A backup checksumja eltér.');
        }
        final archive = ExtrArchive.create(
          report: payload,
          files: {'runs/payload.txt': payload},
          metadata: {'moduleId': moduleId},
        );
        final extracted = ExtrArchive.extractAndVerify(archive);
        if (extracted['runs/payload.txt'] == null) {
          throw StateError('Az archive fájl hiányzik.');
        }
        return 'Archive és Backup/Restore rendben';
      }),
      await _check('core.import-export', () {
        final jsonBytes = ExtrExport.json({'moduleId': moduleId, 'ok': true});
        final csvBytes = ExtrExport.csv([
          ['module', 'value'],
          [moduleId, 'ok'],
        ]);
        final zipBytes = ExtrExport.zip(
          report: jsonBytes,
          files: {'runs/data.csv': csvBytes},
          metadata: {'moduleId': moduleId},
        );
        final decoded = ExtrImport.json(jsonBytes);
        final csv = ExtrImport.csv(csvBytes);
        final files = ExtrImport.zip(zipBytes);
        if (decoded is! Map ||
            decoded['ok'] != true ||
            csv.length != 2 ||
            files['runs/data.csv'] == null) {
          throw StateError('Az Import/Export round-trip eltér.');
        }
        return 'JSON/CSV/ZIP Import/Export rendben';
      }),
      await _check('core.handoff', () {
        final envelope = ExtrHandoffEnvelope(
          source: moduleId,
          target: 'extr-system-shell',
          type: 'core-contract-probe',
          payload: {'protocolVersion': protocolVersion},
        );
        final restored = ExtrHandoffEnvelope.fromBytes(envelope.toBytes());
        if (restored.source != moduleId ||
            restored.target != 'extr-system-shell') {
          throw StateError('A handoff envelope célja eltér.');
        }
        return 'Handoff envelope és integritás rendben';
      }),
      await _check('core.image-pipeline', () {
        final original = Uint8List.fromList(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
          ),
        );
        final variant = ExtrImagePipeline.normalize(original);
        if (variant.bytes.isEmpty ||
            variant.checksum == ExtrSha256.bytes(original)) {
          throw StateError('A képpipeline nem adott származtatott variánst.');
        }
        return 'származtatott képvariáns rendben';
      }),
      await _check('core.pdf-engine', () async {
        final bytes = await ExtrPdfEngine.report(
          title: 'ExtrSystem external test',
          moduleId: moduleId,
          profile: ExtrPdfProfile.diagnostic,
          template: ExtrPdfTemplate.shellStatus,
          lines: ['Core PDF Engine rendben'],
        );
        if (bytes.length < 500) throw StateError('A PDF túl rövid.');
        return '${bytes.length} bájt PDF';
      }),
    ];
    if (includeStorage) {
      checks.add(
        await _check('core.storage', () async {
          final storage = ExtrStorage(moduleId: 'external-test-$moduleId');
          final file = await storage.writeAtomic(
            'runs/round-trip.txt',
            utf8.encode('ok'),
          );
          if (await file.readAsString() != 'ok') {
            throw StateError('A tárolási round-trip sikertelen.');
          }
          return 'atomikus tárolás rendben';
        }),
      );
    }
    if (moduleProbe != null) {
      checks.add(
        await _check('module.$moduleId', () async {
          final detail = await moduleProbe();
          return detail ?? 'modul-próba rendben';
        }),
      );
    }
    return ExtrTestReport(
      protocolVersion: protocolVersion,
      moduleId: moduleId,
      version: version,
      uiContract: uiContract,
      coreVersion: coreVersion,
      checks: checks,
    );
  }

  static Future<ExtrTestCheck> _check(
    String id,
    FutureOrString Function() action,
  ) async {
    try {
      return ExtrTestCheck(id: id, passed: true, detail: await action());
    } catch (error) {
      return ExtrTestCheck(id: id, passed: false, detail: '$error');
    }
  }
}

typedef FutureOrString = FutureOr<String>;
