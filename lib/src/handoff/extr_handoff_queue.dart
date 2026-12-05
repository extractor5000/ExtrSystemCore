import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'extr_handoff.dart';
import '../security/extr_security_engine.dart';

/// Shared encrypted queue for module-to-module Core handoff envelopes.
final class ExtrHandoffQueue {
  ExtrHandoffQueue({Directory? directory, ExtrSecurityEngine? security})
    : _directory = directory,
      _security = security ?? ExtrSecurityEngine(moduleId: 'extr-handoff');

  static const _fileName = 'extr-handoff/messages.json';
  static const maxMessages = 100;

  final Directory? _directory;
  final ExtrSecurityEngine _security;

  Future<File> _file() async {
    final root = _directory ?? await _defaultDirectory();
    final file = File('${root.path}${Platform.pathSeparator}$_fileName');
    await file.parent.create(recursive: true);
    return file;
  }

  Future<List<ExtrHandoffEnvelope>> load() async {
    final file = await _file();
    if (!await file.exists()) return <ExtrHandoffEnvelope>[];
    final raw = utf8.decode(
      await _security.openBytes(await file.readAsBytes()),
    );
    final decoded = jsonDecode(raw);
    if (decoded is! List ||
        decoded.length > maxMessages ||
        decoded.any((item) => item is! String)) {
      throw const FormatException('The handoff queue format is invalid.');
    }
    return [
      for (final item in decoded.cast<String>())
        ExtrHandoffEnvelope.fromBytes(base64Decode(item)),
    ];
  }

  Future<void> send(ExtrHandoffEnvelope envelope) async {
    final items = await load();
    items.insert(0, envelope);
    await _save(items.take(maxMessages).toList(growable: false));
  }

  Future<void> removeWhere(bool Function(ExtrHandoffEnvelope) test) async {
    final items = await load();
    await _save(items.where((item) => !test(item)).toList(growable: false));
  }

  Future<void> _save(Iterable<ExtrHandoffEnvelope> items) async {
    final payload = jsonEncode([
      for (final item in items) base64Encode(item.toBytes()),
    ]);
    final file = await _file();
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsBytes(
      await _security.sealBytes(Uint8List.fromList(utf8.encode(payload))),
      flush: true,
    );
    if (await file.exists()) await file.rename('${file.path}.bak');
    try {
      await temporary.rename(file.path);
      final backup = File('${file.path}.bak');
      if (await backup.exists()) await backup.delete();
    } catch (_) {
      if (await temporary.exists()) await temporary.delete();
      final backup = File('${file.path}.bak');
      if (!await file.exists() && await backup.exists())
        await backup.rename(file.path);
      rethrow;
    }
  }

  Future<Directory> _defaultDirectory() async {
    final root = Directory((await getApplicationSupportDirectory()).path);
    await root.create(recursive: true);
    return root;
  }
}
