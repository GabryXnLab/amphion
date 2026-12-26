import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/filters.dart';
import '../core/hash.dart';
import '../core/models.dart';
import '../core/path_utils.dart';
import '../core/result.dart';

/// Eccezione sollevata durante operazioni di I/O locale.
class LocalFsException implements Exception {
  const LocalFsException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      cause == null ? 'LocalFsException: $message' : 'LocalFsException: $message ($cause)';
}

/// Astrazione del filesystem del dispositivo per consentire test ermetici in
/// memoria e un'implementazione reale basata su `dart:io`.
abstract class LocalFs {
  /// Scansiona ricorsivamente [rootPath] rispettando [filter] e ignorando i
  /// collegamenti simbolici (`followLinks: false`).
  Future<LocalScanResult> scan(String rootPath, SyncFilter filter);

  /// Calcola l'MD5 del file indicato da [relativePath].
  Future<String> readMd5(String rootPath, String relativePath);

  /// Apre uno stream di lettura sul file indicato.
  Stream<List<int>> openRead(String rootPath, String relativePath);

  /// Legge i metadati del percorso indicato con semantica a tre stati.
  Future<ReadOutcome<LocalEntry>> stat(String rootPath, String relativePath);

  /// Scrive [stream] su file `.part` con sidecar `.part.meta`, verifica
  /// l'eventuale [expectedMd5] dopo il `flush` e rinomina in modo atomico.
  Future<LocalEntry> writeStream(
    String rootPath,
    String relativePath,
    Stream<List<int>> stream, {
    String? expectedMd5,
    int? modifiedMs,
    String? partTag,
  });

  /// Sposta il file nel cestino `.amphion-trash/` assicurando il marker `.nomedia`.
  Future<void> moveToTrash(String rootPath, String relativePath, DateTime now);

  /// Elimina definitivamente i file del cestino più vecchi di [retentionDays].
  Future<int> cleanTrash(String rootPath, int retentionDays, DateTime now);

  /// Elimina definitivamente un file o una cartella vuota.
  Future<void> deleteFile(String rootPath, String relativePath);

  /// Rinomina o sposta un file o cartella all'interno di [rootPath].
  Future<void> rename(String rootPath, String fromRel, String toRel);

  /// Crea ricorsivamente la cartella indicata dentro [rootPath].
  Future<void> ensureDir(String rootPath, String relativePath);

  /// Verifica se il percorso indicato esiste con semantica a tre stati.
  Future<ReadOutcome<bool>> exists(String rootPath, String relativePath);
}

DateTime? _parseTrashBucketDate(String relativePath) {
  final parts = normalizeRelativePath(relativePath).split('/');
  if (parts.length < 3 || parts[0] != RealLocalFs._trashDirName) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(parts[1]);
  if (match == null) return null;
  final year = int.tryParse(match.group(1)!);
  final month = int.tryParse(match.group(2)!);
  final day = int.tryParse(match.group(3)!);
  if (year == null || month == null || day == null) return null;
  return DateTime.utc(year, month, day);
}

/// Implementazione reale di [LocalFs] basata su `dart:io`.
class RealLocalFs implements LocalFs {
  const RealLocalFs();

  static const _trashDirName = '.amphion-trash';

  String _resolve(String rootPath, String relativePath) {
    final normalized = normalizeRelativePath(relativePath);
    if (normalized.isEmpty) return rootPath;
    return p.joinAll([rootPath, ...normalized.split('/')]);
  }

  @override
  Future<LocalScanResult> scan(String rootPath, SyncFilter filter) async {
    final root = Directory(rootPath);
    final warnings = <String>[];
    final entries = <LocalEntry>[];
    final nomediaDirs = <String>{};
    final excludedPaths = <String>{};
    final pathFilter = PathFilter(filter);

    final bool rootExists;
    try {
      rootExists = await root.exists();
    } on FileSystemException catch (e) {
      return LocalScanResult(
        rootState: ReadState.unknown,
        error: 'Impossibile accedere a $rootPath: ${e.message}',
      );
    }

    if (!rootExists) {
      return const LocalScanResult(rootState: ReadState.absent);
    }

    // Prima raccolta ricorsiva senza seguire link simbolici per individuare
    // anche tutti i marker `.nomedia` prima di filtrare.
    final rawEntities = <({String rel, bool isDir, FileStat stat})>[];
    Future<void> walk(Directory dir, String relPrefix) async {
      List<FileSystemEntity> children;
      try {
        children = await dir.list(recursive: false, followLinks: false).toList();
      } on FileSystemException catch (e) {
        warnings.add('Lettura cartella fallita ($relPrefix): ${e.message}');
        return;
      }

      for (final entity in children) {
        final name = p.basename(entity.path);
        final rel = normalizeRelativePath(
          relPrefix.isEmpty ? name : '$relPrefix/$name',
        );
        if (isReservedAmphionPath(rel)) {
          excludedPaths.add(rel);
          continue;
        }

        final type = await FileSystemEntity.type(
          entity.path,
          followLinks: false,
        );
        if (type == FileSystemEntityType.link) {
          warnings.add('Link simbolico ignorato: $rel');
          continue;
        }

        if (name == '.nomedia' && type == FileSystemEntityType.file) {
          nomediaDirs.add(relPrefix);
          continue;
        }

        FileStat st;
        try {
          st = await entity.stat();
        } on FileSystemException catch (e) {
          warnings.add('Stat fallita ($rel): ${e.message}');
          continue;
        }

        if (type == FileSystemEntityType.directory) {
          rawEntities.add((rel: rel, isDir: true, stat: st));
          await walk(Directory(entity.path), rel);
        } else if (type == FileSystemEntityType.file) {
          rawEntities.add((rel: rel, isDir: false, stat: st));
        }
      }
    }

    await walk(root, '');

    for (final item in rawEntities) {
      final excluded = pathFilter.isExcluded(
        item.rel,
        isDir: item.isDir,
        sizeBytes: item.isDir ? null : item.stat.size,
        nomediaDirs: nomediaDirs,
      );
      if (excluded) {
        excludedPaths.add(item.rel);
        continue;
      }
      entries.add(
        LocalEntry(
          relativePath: item.rel,
          isDir: item.isDir,
          size: item.isDir ? 0 : item.stat.size,
          modifiedMs: item.stat.modified.millisecondsSinceEpoch,
        ),
      );
    }

    return LocalScanResult(
      rootState: ReadState.present,
      entries: entries,
      nomediaDirs: nomediaDirs,
      excludedPaths: excludedPaths,
      warnings: warnings,
    );
  }

  @override
  Future<String> readMd5(String rootPath, String relativePath) async {
    final file = File(_resolve(rootPath, relativePath));
    return computeFileMd5(file);
  }

  @override
  Stream<List<int>> openRead(String rootPath, String relativePath) {
    final file = File(_resolve(rootPath, relativePath));
    return file.openRead();
  }

  @override
  Future<ReadOutcome<LocalEntry>> stat(
    String rootPath,
    String relativePath,
  ) async {
    final fullPath = _resolve(rootPath, relativePath);
    try {
      final type = await FileSystemEntity.type(fullPath, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        return ReadOutcome.absent();
      }
      if (type == FileSystemEntityType.link) {
        return ReadOutcome.unknown('Link simbolico non seguito: $relativePath');
      }
      final st = await FileStat.stat(fullPath);
      final isDir = type == FileSystemEntityType.directory;
      return ReadOutcome.present(
        LocalEntry(
          relativePath: normalizeRelativePath(relativePath),
          isDir: isDir,
          size: isDir ? 0 : st.size,
          modifiedMs: st.modified.millisecondsSinceEpoch,
        ),
      );
    } on FileSystemException catch (e) {
      return ReadOutcome.unknown(e.message);
    }
  }

  @override
  Future<LocalEntry> writeStream(
    String rootPath,
    String relativePath,
    Stream<List<int>> stream, {
    String? expectedMd5,
    int? modifiedMs,
    String? partTag,
  }) async {
    final normalized = normalizeRelativePath(relativePath);
    final target = File(_resolve(rootPath, normalized));
    await target.parent.create(recursive: true);

    final tag = (partTag ?? 'sync').replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final partFile = File('${target.path}.$tag.part');
    final metaFile = File('${partFile.path}.meta');

    // Se esiste un `.part` senza sidecar coerente viene scartato per evitare
    // concatenazioni corrotte da trasferimenti precedenti.
    if (await partFile.exists()) {
      final compatible = await _isPartMetaCompatible(metaFile, expectedMd5);
      if (!compatible) {
        await _deleteIfExists(partFile);
        await _deleteIfExists(metaFile);
      }
    }

    await writeStringAtomic(
      metaFile,
      jsonEncode({
        'relativePath': normalized,
        'expectedMd5': expectedMd5,
        'tag': tag,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );

    IOSink? sink;
    var size = 0;
    try {
      sink = partFile.openWrite(mode: FileMode.write);
      await for (final chunk in stream) {
        sink.add(chunk);
        size += chunk.length;
      }
      await sink.flush();
      await sink.close();
      sink = null;

      final actualMd5 = await computeFileMd5(partFile);
      if (expectedMd5 != null &&
          expectedMd5.isNotEmpty &&
          actualMd5.toLowerCase() != expectedMd5.toLowerCase()) {
        throw LocalFsException(
          'Verifica MD5 fallita per $normalized '
          '(atteso: $expectedMd5, ottenuto: $actualMd5)',
        );
      }

      await partFile.rename(target.path);
      await _deleteIfExists(metaFile);

      if (modifiedMs != null) {
        try {
          await target.setLastModified(
            DateTime.fromMillisecondsSinceEpoch(modifiedMs),
          );
        } on FileSystemException {
          // Su alcuni storage Android setLastModified può fallire senza compromettere il file.
        }
      }

      final st = await target.stat();
      return LocalEntry(
        relativePath: normalized,
        isDir: false,
        size: size,
        modifiedMs: st.modified.millisecondsSinceEpoch,
        md5: actualMd5,
      );
    } catch (_) {
      await sink?.close();
      await _deleteIfExists(partFile);
      await _deleteIfExists(metaFile);
      rethrow;
    }
  }

  Future<bool> _isPartMetaCompatible(File metaFile, String? expectedMd5) async {
    if (!await metaFile.exists()) return false;
    try {
      final decoded = jsonDecode(await metaFile.readAsString());
      if (decoded is! Map<String, dynamic>) return false;
      return decoded['expectedMd5'] == expectedMd5;
    } catch (_) {
      return false;
    }
  }

  Future<void> _deleteIfExists(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on FileSystemException {
      // Ignora errori di pulizia sui file temporanei.
    }
  }

  @override
  Future<void> moveToTrash(
    String rootPath,
    String relativePath,
    DateTime now,
  ) async {
    final normalized = normalizeRelativePath(relativePath);
    final source = File(_resolve(rootPath, normalized));
    if (!await source.exists()) return;

    final trashRoot = Directory(p.join(rootPath, _trashDirName));
    await trashRoot.create(recursive: true);

    final nomedia = File(p.join(trashRoot.path, '.nomedia'));
    if (!await nomedia.exists()) {
      await nomedia.writeAsString('', flush: true);
    }

    final bucket =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final target = File(
      p.joinAll([trashRoot.path, bucket, ...normalized.split('/')]),
    );
    await target.parent.create(recursive: true);
    await source.rename(target.path);
  }

  @override
  Future<int> cleanTrash(
    String rootPath,
    int retentionDays,
    DateTime now,
  ) async {
    final trashRoot = Directory(p.join(rootPath, _trashDirName));
    if (!await trashRoot.exists()) return 0;

    final cutoff = now.subtract(Duration(days: retentionDays));
    var removed = 0;

    await for (final entity in trashRoot.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      if (p.basename(entity.path) == '.nomedia') continue;
      try {
        final rel = p.relative(entity.path, from: rootPath);
        final bucketDate = _parseTrashBucketDate(rel);
        final effectiveDate = bucketDate ?? (await entity.stat()).modified;
        if (effectiveDate.isBefore(cutoff)) {
          await entity.delete();
          removed++;
        }
      } on FileSystemException {
        // Ignora singoli file inaccessibili durante la pulizia periodica.
      }
    }
    return removed;
  }

  @override
  Future<void> deleteFile(String rootPath, String relativePath) async {
    final fullPath = _resolve(rootPath, relativePath);
    final type = await FileSystemEntity.type(fullPath, followLinks: false);
    if (type == FileSystemEntityType.notFound) return;
    if (type == FileSystemEntityType.directory) {
      await Directory(fullPath).delete();
    } else {
      await File(fullPath).delete();
    }
  }

  @override
  Future<void> rename(String rootPath, String fromRel, String toRel) async {
    final fromPath = _resolve(rootPath, fromRel);
    final toPath = _resolve(rootPath, toRel);
    final targetParent = Directory(p.dirname(toPath));
    await targetParent.create(recursive: true);

    final type = await FileSystemEntity.type(fromPath, followLinks: false);
    if (type == FileSystemEntityType.directory) {
      await Directory(fromPath).rename(toPath);
    } else {
      await File(fromPath).rename(toPath);
    }
  }

  @override
  Future<void> ensureDir(String rootPath, String relativePath) async {
    final dir = Directory(_resolve(rootPath, relativePath));
    await dir.create(recursive: true);
  }

  @override
  Future<ReadOutcome<bool>> exists(String rootPath, String relativePath) async {
    try {
      final type = await FileSystemEntity.type(
        _resolve(rootPath, relativePath),
        followLinks: false,
      );
      return ReadOutcome.present(type != FileSystemEntityType.notFound);
    } on FileSystemException catch (e) {
      return ReadOutcome.unknown(e.message);
    }
  }
}

/// Voce memorizzata da [InMemoryLocalFs].
class _MemoryNode {
  _MemoryNode({
    required this.isDir,
    required this.modifiedMs,
    List<int>? bytes,
    this.isSymlink = false,
  }) : bytes = bytes ?? <int>[];

  final bool isDir;
  final bool isSymlink;
  int modifiedMs;
  List<int> bytes;
}

/// Implementazione completa in memoria di [LocalFs] per test unitari deterministici.
class InMemoryLocalFs implements LocalFs {
  InMemoryLocalFs({
    this.rootState = ReadState.present,
    this.rootError,
    this.onBeforeDelete,
    this.onAfterWrite,
  });

  /// Stato simulato della cartella radice.
  ReadState rootState;

  /// Messaggio di errore restituito quando [rootState] è [ReadState.unknown].
  String? rootError;

  /// Hook opzionale invocato prima di ogni eliminazione (es. per simulare
  /// modifiche concorrenti durante la sync).
  Future<void> Function(String rootPath, String relativePath)? onBeforeDelete;

  /// Hook opzionale invocato dopo ogni scrittura completata.
  Future<void> Function(String rootPath, String relativePath)? onAfterWrite;

  final Map<String, Map<String, _MemoryNode>> _roots = {};
  final Map<String, String> _permissionErrors = {};

  Map<String, _MemoryNode> _bucket(String rootPath) =>
      _roots.putIfAbsent(rootPath, () => {});

  /// Aggiunge o sovrascrive un file in memoria.
  void putFile(
    String rootPath,
    String relativePath,
    List<int> bytes, {
    int? modifiedMs,
  }) {
    final normalized = normalizeRelativePath(relativePath);
    final bucket = _bucket(rootPath);
    _ensureParentDirs(bucket, normalized);
    bucket[normalized] = _MemoryNode(
      isDir: false,
      bytes: List<int>.from(bytes),
      modifiedMs: modifiedMs ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Aggiunge una cartella vuota in memoria.
  void putDir(String rootPath, String relativePath, {int? modifiedMs}) {
    final normalized = normalizeRelativePath(relativePath);
    if (normalized.isEmpty) return;
    final bucket = _bucket(rootPath);
    _ensureParentDirs(bucket, normalized);
    bucket[normalized] = _MemoryNode(
      isDir: true,
      modifiedMs: modifiedMs ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Aggiunge un link simbolico simulato che verrà ignorato da [scan].
  void putSymlink(String rootPath, String relativePath) {
    final normalized = normalizeRelativePath(relativePath);
    final bucket = _bucket(rootPath);
    bucket[normalized] = _MemoryNode(
      isDir: false,
      isSymlink: true,
      modifiedMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Simula un errore di permesso sulla lettura/stat di un percorso specifico.
  void setPermissionError(String rootPath, String relativePath, String error) {
    _permissionErrors['$rootPath::${normalizeRelativePath(relativePath)}'] =
        error;
  }

  /// Rimuove un errore di permesso simulato.
  void clearPermissionError(String rootPath, String relativePath) {
    _permissionErrors.remove('$rootPath::${normalizeRelativePath(relativePath)}');
  }

  /// Legge i byte grezzi di un file in memoria (helper per asserzioni nei test).
  List<int>? peekBytes(String rootPath, String relativePath) {
    final node = _roots[rootPath]?[normalizeRelativePath(relativePath)];
    if (node == null || node.isDir || node.isSymlink) return null;
    return List<int>.from(node.bytes);
  }

  void _ensureParentDirs(Map<String, _MemoryNode> bucket, String normalized) {
    final segments = normalized.split('/');
    var prefix = '';
    for (var i = 0; i < segments.length - 1; i++) {
      prefix = i == 0 ? segments[i] : '$prefix/${segments[i]}';
      bucket.putIfAbsent(
        prefix,
        () => _MemoryNode(
          isDir: true,
          modifiedMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
  }

  @override
  Future<LocalScanResult> scan(String rootPath, SyncFilter filter) async {
    if (rootState == ReadState.unknown) {
      return LocalScanResult(
        rootState: ReadState.unknown,
        error: rootError ?? 'Permesso negato su $rootPath',
      );
    }
    if (rootState == ReadState.absent) {
      return const LocalScanResult(rootState: ReadState.absent);
    }

    final bucket = _bucket(rootPath);
    final pathFilter = PathFilter(filter);
    final warnings = <String>[];
    final nomediaDirs = <String>{};
    final excludedPaths = <String>{};
    final entries = <LocalEntry>[];

    // Prima individua tutti i marker `.nomedia`.
    for (final entry in bucket.entries) {
      final rel = entry.key;
      final node = entry.value;
      if (node.isSymlink) continue;
      if (!node.isDir && p.posix.basename(rel) == '.nomedia') {
        final idx = rel.lastIndexOf('/');
        nomediaDirs.add(idx == -1 ? '' : rel.substring(0, idx));
      }
    }

    for (final entry in bucket.entries) {
      final rel = entry.key;
      final node = entry.value;

      final permErr = _permissionErrors['$rootPath::$rel'];
      if (permErr != null) {
        warnings.add('Errore di permesso ($rel): $permErr');
        continue;
      }

      if (node.isSymlink) {
        warnings.add('Link simbolico ignorato: $rel');
        continue;
      }

      if (!node.isDir && p.posix.basename(rel) == '.nomedia') {
        continue;
      }

      if (pathFilter.isExcluded(
        rel,
        isDir: node.isDir,
        sizeBytes: node.isDir ? null : node.bytes.length,
        nomediaDirs: nomediaDirs,
      )) {
        excludedPaths.add(rel);
        continue;
      }

      entries.add(
        LocalEntry(
          relativePath: rel,
          isDir: node.isDir,
          size: node.isDir ? 0 : node.bytes.length,
          modifiedMs: node.modifiedMs,
        ),
      );
    }

    return LocalScanResult(
      rootState: ReadState.present,
      entries: entries,
      nomediaDirs: nomediaDirs,
      excludedPaths: excludedPaths,
      warnings: warnings,
    );
  }

  @override
  Future<String> readMd5(String rootPath, String relativePath) async {
    final normalized = normalizeRelativePath(relativePath);
    final permErr = _permissionErrors['$rootPath::$normalized'];
    if (permErr != null) throw LocalFsException(permErr);

    final node = _bucket(rootPath)[normalized];
    if (node == null || node.isDir || node.isSymlink) {
      throw LocalFsException('File assente: $normalized');
    }
    return computeBytesMd5(node.bytes);
  }

  @override
  Stream<List<int>> openRead(String rootPath, String relativePath) async* {
    final normalized = normalizeRelativePath(relativePath);
    final permErr = _permissionErrors['$rootPath::$normalized'];
    if (permErr != null) throw LocalFsException(permErr);

    final node = _bucket(rootPath)[normalized];
    if (node == null || node.isDir || node.isSymlink) {
      throw LocalFsException('File assente: $normalized');
    }
    yield List<int>.from(node.bytes);
  }

  @override
  Future<ReadOutcome<LocalEntry>> stat(
    String rootPath,
    String relativePath,
  ) async {
    if (rootState == ReadState.unknown) {
      return ReadOutcome.unknown(rootError ?? 'Radice illeggibile');
    }
    final normalized = normalizeRelativePath(relativePath);
    final permErr = _permissionErrors['$rootPath::$normalized'];
    if (permErr != null) return ReadOutcome.unknown(permErr);

    final node = _bucket(rootPath)[normalized];
    if (node == null) return ReadOutcome.absent();
    if (node.isSymlink) {
      return ReadOutcome.unknown('Link simbolico non seguito: $normalized');
    }
    return ReadOutcome.present(
      LocalEntry(
        relativePath: normalized,
        isDir: node.isDir,
        size: node.isDir ? 0 : node.bytes.length,
        modifiedMs: node.modifiedMs,
      ),
    );
  }

  @override
  Future<LocalEntry> writeStream(
    String rootPath,
    String relativePath,
    Stream<List<int>> stream, {
    String? expectedMd5,
    int? modifiedMs,
    String? partTag,
  }) async {
    final normalized = normalizeRelativePath(relativePath);
    final buffer = <int>[];
    await for (final chunk in stream) {
      buffer.addAll(chunk);
    }

    final actualMd5 = computeBytesMd5(buffer);
    if (expectedMd5 != null &&
        expectedMd5.isNotEmpty &&
        actualMd5.toLowerCase() != expectedMd5.toLowerCase()) {
      throw LocalFsException(
        'Verifica MD5 fallita per $normalized '
        '(atteso: $expectedMd5, ottenuto: $actualMd5)',
      );
    }

    final bucket = _bucket(rootPath);
    _ensureParentDirs(bucket, normalized);
    final ts = modifiedMs ?? DateTime.now().millisecondsSinceEpoch;
    bucket[normalized] = _MemoryNode(
      isDir: false,
      bytes: buffer,
      modifiedMs: ts,
    );

    if (onAfterWrite != null) {
      await onAfterWrite!(rootPath, normalized);
    }

    return LocalEntry(
      relativePath: normalized,
      isDir: false,
      size: buffer.length,
      modifiedMs: ts,
      md5: actualMd5,
    );
  }

  @override
  Future<void> moveToTrash(
    String rootPath,
    String relativePath,
    DateTime now,
  ) async {
    final normalized = normalizeRelativePath(relativePath);
    final bucket = _bucket(rootPath);
    final node = bucket[normalized];
    if (node == null) return;

    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    putFile(rootPath, '.amphion-trash/.nomedia', const [], modifiedMs: now.millisecondsSinceEpoch);
    final trashPath = '.amphion-trash/$day/$normalized';
    _ensureParentDirs(bucket, trashPath);
    bucket[trashPath] = node;
    bucket.remove(normalized);
  }

  @override
  Future<int> cleanTrash(
    String rootPath,
    int retentionDays,
    DateTime now,
  ) async {
    final bucket = _bucket(rootPath);
    final cutoffMs =
        now.subtract(Duration(days: retentionDays)).millisecondsSinceEpoch;
    final toRemove = <String>[];
    for (final entry in bucket.entries) {
      if (!entry.key.startsWith('.amphion-trash/')) continue;
      if (entry.value.isDir) continue;
      if (p.posix.basename(entry.key) == '.nomedia') continue;
      final bucketDate = _parseTrashBucketDate(entry.key);
      final effectiveMs =
          bucketDate?.millisecondsSinceEpoch ?? entry.value.modifiedMs;
      if (effectiveMs < cutoffMs) {
        toRemove.add(entry.key);
      }
    }
    for (final key in toRemove) {
      bucket.remove(key);
    }
    return toRemove.length;
  }

  @override
  Future<void> deleteFile(String rootPath, String relativePath) async {
    final normalized = normalizeRelativePath(relativePath);
    if (onBeforeDelete != null) {
      await onBeforeDelete!(rootPath, normalized);
    }
    _bucket(rootPath).remove(normalized);
  }

  @override
  Future<void> rename(String rootPath, String fromRel, String toRel) async {
    final from = normalizeRelativePath(fromRel);
    final to = normalizeRelativePath(toRel);
    final bucket = _bucket(rootPath);
    final node = bucket.remove(from);
    if (node == null) {
      throw LocalFsException('Percorso sorgente assente: $from');
    }
    _ensureParentDirs(bucket, to);
    bucket[to] = node;
  }

  @override
  Future<void> ensureDir(String rootPath, String relativePath) async {
    putDir(rootPath, relativePath);
  }

  @override
  Future<ReadOutcome<bool>> exists(String rootPath, String relativePath) async {
    if (rootState == ReadState.unknown) {
      return ReadOutcome.unknown(rootError ?? 'Radice illeggibile');
    }
    final normalized = normalizeRelativePath(relativePath);
    final permErr = _permissionErrors['$rootPath::$normalized'];
    if (permErr != null) return ReadOutcome.unknown(permErr);
    return ReadOutcome.present(_bucket(rootPath).containsKey(normalized));
  }
}
