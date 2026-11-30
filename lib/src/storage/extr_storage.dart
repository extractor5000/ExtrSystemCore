import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../security/extr_security_engine.dart';

/// Application-scoped storage used by both standalone modules and the Shell.
/// Every write is committed through a temporary sibling before replacement.
final class ExtrStorage {
  ExtrStorage({
    required this.moduleId,
    Directory? root,
    ExtrSecurityEngine? security,
  }) : _root = root,
       _security = security;

  final String moduleId;
  final Directory? _root;
  final ExtrSecurityEngine? _security;

  Future<Directory> moduleDirectory() async {
    final root = _root ?? await getApplicationSupportDirectory();
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}extr_system${Platform.pathSeparator}$moduleId',
    );
    await directory.create(recursive: true);
    return directory;
  }

  Future<File> file(String relativePath) async {
    _validateRelativePath(relativePath);
    final directory = await moduleDirectory();
    final target = File(
      '${directory.path}${Platform.pathSeparator}$relativePath',
    );
    await target.parent.create(recursive: true);
    return target;
  }

  Future<File> writeAtomic(String relativePath, List<int> bytes) async {
    final target = await file(relativePath);
    final temporary = File(
      '${target.path}.tmp-${DateTime.now().microsecondsSinceEpoch}',
    );
    final backup = File(
      '${target.path}.bak-${DateTime.now().microsecondsSinceEpoch}',
    );
    try {
      await temporary.writeAsBytes(bytes, flush: true);
      if (target.existsSync()) await target.rename(backup.path);
      final committed = await temporary.rename(target.path);
      if (backup.existsSync()) await backup.delete();
      return committed;
    } catch (_) {
      if (temporary.existsSync()) await temporary.delete();
      if (!target.existsSync() && backup.existsSync()) {
        await backup.rename(target.path);
      }
      rethrow;
    }
  }

  Future<File> writeEncrypted(String relativePath, Uint8List bytes) async {
    final engine = _security ?? ExtrSecurityEngine(moduleId: moduleId);
    return writeAtomic(relativePath, await engine.sealBytes(bytes));
  }

  Future<Uint8List> readEncrypted(String relativePath) async {
    final engine = _security ?? ExtrSecurityEngine(moduleId: moduleId);
    final target = await file(relativePath);
    return engine.openBytes(await target.readAsBytes());
  }

  Future<void> removeCache() async {
    final directory = Directory(
      '${(await moduleDirectory()).path}${Platform.pathSeparator}cache',
    );
    if (directory.existsSync()) await directory.delete(recursive: true);
  }

  Future<List<File>> findOrphans({
    required Iterable<String> referencedPaths,
    bool includeCache = false,
  }) async {
    final referenced = referencedPaths.map(_normalize).toSet();
    final directory = await moduleDirectory();
    final orphans = <File>[];
    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File) continue;
      final relative = _normalize(
        entity.path.substring(directory.path.length + 1),
      );
      if (!includeCache && relative.startsWith('cache/')) continue;
      if (relative.endsWith('.tmp') ||
          relative.contains('.tmp-') ||
          relative.contains('.bak-')) {
        orphans.add(entity);
      } else if (!referenced.contains(relative)) {
        orphans.add(entity);
      }
    }
    return orphans;
  }

  Future<int> size({bool includeCache = true}) async {
    final directory = await moduleDirectory();
    var total = 0;
    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is! File) continue;
      if (!includeCache &&
          entity.path.contains(
            '${Platform.pathSeparator}cache${Platform.pathSeparator}',
          ))
        continue;
      total += await entity.length();
    }
    return total;
  }

  void _validateRelativePath(String value) {
    if (value.trim().isEmpty || value.startsWith('/') || value.contains('..')) {
      throw ArgumentError.value(
        value,
        'relativePath',
        'must stay inside the module directory',
      );
    }
  }

  String _normalize(String value) => value.replaceAll('\\', '/');
}
