/// Astrazione del filesystem remoto, adattatore Google Drive e fake in memoria.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../core/filters.dart';
import '../core/models.dart';
import '../core/path_utils.dart';
import '../core/result.dart';
import 'drive_client.dart';
import 'drive_models.dart';

/// Interfaccia astratta del filesystem remoto usata dal motore di sync.
abstract class RemoteFs {
  /// Scansiona ricorsivamente la cartella [rootFolderId] applicando [filter].
  Future<RemoteScanResult> scan(String rootFolderId, SyncFilter filter);

  /// Legge i metadati di un singolo file o cartella; `null` se assente.
  Future<RemoteEntry?> getFile(String fileId);

  /// Crea una cartella [name] dentro [parentId].
  Future<RemoteEntry> createFolder(String parentId, String name);

  /// Carica un file nuovo o aggiorna [existingFileId].
  Future<RemoteEntry> uploadFile({
    required String parentId,
    required String name,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    String? existingFileId,
    DateTime? modifiedTime,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  });

  /// Apre il download di [fileId], opzionalmente partendo da [offset].
  Future<Stream<List<int>>> openDownload(String fileId, {int offset = 0});

  /// Sposta [fileId] nel cestino.
  Future<void> trashFile(String fileId);

  /// Rinomina e/o sposta [fileId] tra cartelle.
  Future<RemoteEntry> renameOrMove(
    String fileId, {
    String? newName,
    String? newParentId,
    String? oldParentId,
  });
}

/// Adattatore di [RemoteFs] basato su [DriveClient].
class GoogleDriveRemote implements RemoteFs {
  GoogleDriveRemote(this.client);

  final DriveClient client;

  @override
  Future<RemoteScanResult> scan(String rootFolderId, SyncFilter filter) =>
      client.listRecursiveBfs(rootFolderId, filter: filter);

  @override
  Future<RemoteEntry?> getFile(String fileId) async {
    final entry = await client.getMetadata(fileId);
    if (entry == null) return null;
    return _toRemoteEntry(entry, entry.name);
  }

  @override
  Future<RemoteEntry> createFolder(String parentId, String name) async {
    final entry = await client.createFolder(name, parentId);
    return _toRemoteEntry(entry, entry.name);
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String parentId,
    required String name,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    String? existingFileId,
    DateTime? modifiedTime,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final DriveFolderEntry entry;
    if (totalSize <= client.multipartThreshold) {
      final bytes = await _collectBytes(openFromOffset(0));
      if (isCancelled?.call() == true) {
        throw const DriveException(
          'Operazione su Google Drive annullata',
          reason: 'cancelled',
        );
      }
      entry = await client.uploadMultipart(
        name: name,
        parentId: parentId,
        bytes: bytes,
        existingFileId: existingFileId,
        modifiedTime: modifiedTime,
      );
      onProgress?.call(totalSize, totalSize);
    } else {
      entry = await client.uploadResumable(
        name: name,
        parentId: parentId,
        totalSize: totalSize,
        openFromOffset: openFromOffset,
        existingFileId: existingFileId,
        modifiedTime: modifiedTime,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    }
    return _toRemoteEntry(entry, entry.name);
  }

  @override
  Future<Stream<List<int>>> openDownload(String fileId, {int offset = 0}) =>
      client.downloadToStream(fileId, offset: offset);

  @override
  Future<void> trashFile(String fileId) => client.trashFile(fileId);

  @override
  Future<RemoteEntry> renameOrMove(
    String fileId, {
    String? newName,
    String? newParentId,
    String? oldParentId,
  }) async {
    final entry = await client.moveOrRename(
      fileId,
      newName: newName,
      addParentId: newParentId,
      removeParentId: oldParentId,
    );
    return _toRemoteEntry(entry, entry.name);
  }

  Future<List<int>> _collectBytes(Stream<List<int>> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  static RemoteEntry _toRemoteEntry(DriveFolderEntry entry, String relPath) =>
      RemoteEntry(
        id: entry.id,
        relativePath: relPath,
        name: entry.name,
        isDir: entry.isDir,
        mimeType: entry.mimeType,
        size: entry.size ?? 0,
        modifiedMs: entry.modifiedMs ?? 0,
        md5: entry.md5,
        version: entry.version,
        headRevisionId: entry.headRevisionId,
        ownedByMe: entry.ownedByMe,
        canTrash: entry.canTrash,
        canEdit: entry.canEdit,
        trashed: entry.trashed,
      );
}

/// Nodo interno memorizzato in [InMemoryRemoteFs].
class _MemoryNode {
  _MemoryNode({
    required this.id,
    required this.name,
    required this.parentId,
    required this.mimeType,
    required this.bytes,
    required this.modifiedMs,
    required this.version,
    required this.headRevisionId,
    required this.ownedByMe,
    required this.canTrash,
    required this.canEdit,
    required this.trashed,
    required this.omitMd5,
  });

  final String id;
  String name;
  String? parentId;
  final String mimeType;
  List<int> bytes;
  int modifiedMs;
  int version;
  String headRevisionId;
  bool ownedByMe;
  bool canTrash;
  bool canEdit;
  bool trashed;
  bool omitMd5;

  bool get isDir => mimeType == driveFolderMime;
  bool get isGoogleDoc =>
      mimeType.startsWith(driveGoogleAppsMimePrefix) && !isDir;
}

/// Implementazione completa in memoria di [RemoteFs] per i test unitari.
///
/// Consente di simulare file duplicati, file condivisi non di proprietà,
/// permessi `canTrash = false`, documenti Google senza MD5, race condition
/// prima del cestino ([onBeforeTrash]) e radice illeggibile ([rootState]).
class InMemoryRemoteFs implements RemoteFs {
  InMemoryRemoteFs({
    String rootId = 'root',
    this.rootState = ReadState.present,
    this.rootError,
    this.onBeforeTrash,
    DateTime Function()? clock,
  })  : _rootId = rootId,
        _clock = clock ?? DateTime.now {
    _nodes[rootId] = _MemoryNode(
      id: rootId,
      name: 'root',
      parentId: null,
      mimeType: driveFolderMime,
      bytes: const [],
      modifiedMs: _clock().millisecondsSinceEpoch,
      version: 1,
      headRevisionId: 'rev-1',
      ownedByMe: true,
      canTrash: true,
      canEdit: true,
      trashed: false,
      omitMd5: true,
    );
  }

  final String _rootId;
  final DateTime Function() _clock;
  final Map<String, _MemoryNode> _nodes = {};
  int _nextId = 1;

  /// Stato simulato della radice durante [scan] (es. [ReadState.unknown]).
  ReadState rootState;

  /// Messaggio di errore opzionale restituito quando [rootState] è unknown.
  String? rootError;

  /// Hook eseguito subito prima di [trashFile], utile per testare race in
  /// `downloadThenDelete` (es. modifica remota concorrente).
  Future<void> Function(String fileId)? onBeforeTrash;

  String _allocId(String prefix) => '$prefix-${_nextId++}';

  /// Aggiunge o aggiorna direttamente un file in memoria (helper per test).
  ///
  /// Permette di creare intenzionalmente duplicati con lo stesso [name] nello
  /// stesso [parentId], file non di proprietà (`ownedByMe: false`) o file
  /// senza permesso di cestino (`canTrash: false`).
  RemoteEntry seedFile({
    String? id,
    String? parentId,
    required String name,
    List<int> bytes = const [],
    String mimeType = 'application/octet-stream',
    DateTime? modifiedTime,
    bool ownedByMe = true,
    bool canTrash = true,
    bool canEdit = true,
    bool trashed = false,
    bool omitMd5 = false,
    int version = 1,
    String? headRevisionId,
  }) {
    final nodeId = id ?? _allocId('file');
    final node = _MemoryNode(
      id: nodeId,
      name: name,
      parentId: parentId ?? _rootId,
      mimeType: mimeType,
      bytes: List<int>.from(bytes),
      modifiedMs: (modifiedTime ?? _clock()).millisecondsSinceEpoch,
      version: version,
      headRevisionId: headRevisionId ?? 'rev-$version',
      ownedByMe: ownedByMe,
      canTrash: canTrash,
      canEdit: canEdit,
      trashed: trashed,
      omitMd5: omitMd5,
    );
    _nodes[nodeId] = node;
    return _nodeToEntry(node, name);
  }

  /// Aggiunge una cartella in memoria (helper per test).
  RemoteEntry seedFolder({
    String? id,
    String? parentId,
    required String name,
    bool ownedByMe = true,
    bool canTrash = true,
    bool canEdit = true,
    bool trashed = false,
  }) {
    final nodeId = id ?? _allocId('dir');
    final node = _MemoryNode(
      id: nodeId,
      name: name,
      parentId: parentId ?? _rootId,
      mimeType: driveFolderMime,
      bytes: const [],
      modifiedMs: _clock().millisecondsSinceEpoch,
      version: 1,
      headRevisionId: 'rev-1',
      ownedByMe: ownedByMe,
      canTrash: canTrash,
      canEdit: canEdit,
      trashed: trashed,
      omitMd5: true,
    );
    _nodes[nodeId] = node;
    return _nodeToEntry(node, name);
  }

  /// Aggiunge un documento nativo Google (senza MD5, helper per test).
  RemoteEntry seedGoogleDoc({
    String? id,
    String? parentId,
    required String name,
    String mimeType = 'application/vnd.google-apps.document',
    bool ownedByMe = true,
    bool canTrash = true,
    bool canEdit = true,
  }) =>
      seedFile(
        id: id,
        parentId: parentId,
        name: name,
        bytes: const [],
        mimeType: mimeType,
        ownedByMe: ownedByMe,
        canTrash: canTrash,
        canEdit: canEdit,
        omitMd5: true,
      );

  /// Rimuove o modifica il contenuto di un file esistente simulando un cambio
  /// remoto concorrente (es. dentro [onBeforeTrash]).
  void mutateFile(
    String fileId, {
    List<int>? bytes,
    DateTime? modifiedTime,
    String? name,
  }) {
    final node = _nodes[fileId];
    if (node == null) {
      throw DriveException('File non trovato: $fileId', statusCode: 404);
    }
    if (bytes != null) node.bytes = List<int>.from(bytes);
    if (name != null) node.name = name;
    node.modifiedMs = (modifiedTime ?? _clock()).millisecondsSinceEpoch;
    node.version += 1;
    node.headRevisionId = 'rev-${node.version}';
  }

  @override
  Future<RemoteScanResult> scan(String rootFolderId, SyncFilter filter) async {
    if (rootState != ReadState.present) {
      return RemoteScanResult(
        rootState: rootState,
        error: rootError ??
            (rootState == ReadState.absent
                ? 'Cartella radice assente'
                : 'Errore lettura cartella radice'),
      );
    }

    final root = _nodes[rootFolderId];
    if (root == null || root.trashed) {
      return const RemoteScanResult(rootState: ReadState.absent);
    }
    if (!root.isDir) {
      return RemoteScanResult(
        rootState: ReadState.unknown,
        error: 'L\'ID radice $rootFolderId non è una cartella',
      );
    }

    final pathFilter = PathFilter(filter);
    final entries = <RemoteEntry>[];
    final collisions = <String>[];
    final warnings = <String>[];
    final visitedFolders = <String>{rootFolderId};
    final queue = Queue<({String id, String relPath})>()
      ..add((id: rootFolderId, relPath: ''));

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      final children = _nodes.values
          .where((n) => n.parentId == current.id && !n.trashed)
          .toList(growable: false);

      final seenExact = <String, _MemoryNode>{};
      final seenLower = <String, List<_MemoryNode>>{};

      for (final child in children) {
        final normalizedName = normalizeNfc(child.name);
        final relPath = current.relPath.isEmpty
            ? normalizedName
            : '${current.relPath}/$normalizedName';

        if (pathFilter.isExcluded(
          relPath,
          isDir: child.isDir,
          sizeBytes: child.isDir || child.isGoogleDoc ? null : child.bytes.length,
          mimeType: child.mimeType,
        )) {
          continue;
        }

        if (child.isGoogleDoc) {
          warnings.add(
            'Documento Google ignorato (non scaricabile come file binario): '
            '$relPath',
          );
        }

        final previousExact = seenExact[normalizedName];
        if (previousExact != null) {
          collisions.add(relPath);
          warnings.add(
            'Nome duplicato su Drive in "$relPath" '
            '(id: ${previousExact.id}, ${child.id})',
          );
          continue;
        }
        seenExact[normalizedName] = child;

        final lowerKey = foldKey(normalizedName);
        final lowerBucket = seenLower.putIfAbsent(lowerKey, () => []);
        if (lowerBucket.isNotEmpty) {
          collisions.add(relPath);
          warnings.add(
            'Collisione case-insensitive su Drive in "$relPath" '
            'con "${lowerBucket.first.name}"',
          );
        }
        lowerBucket.add(child);

        entries.add(_nodeToEntry(child, relPath));
        if (child.isDir && visitedFolders.add(child.id)) {
          queue.add((id: child.id, relPath: relPath));
        }
      }
    }

    return RemoteScanResult(
      rootState: ReadState.present,
      entries: entries,
      collisions: collisions,
      warnings: warnings,
    );
  }

  @override
  Future<RemoteEntry?> getFile(String fileId) async {
    final node = _nodes[fileId];
    if (node == null || node.trashed) return null;
    return _nodeToEntry(node, node.name);
  }

  @override
  Future<RemoteEntry> createFolder(String parentId, String name) async {
    final parent = _nodes[parentId];
    if (parent == null || parent.trashed) {
      throw DriveException(
        'Cartella padre non trovata: $parentId',
        statusCode: 404,
      );
    }
    final node = _MemoryNode(
      id: _allocId('dir'),
      name: name,
      parentId: parentId,
      mimeType: driveFolderMime,
      bytes: const [],
      modifiedMs: _clock().millisecondsSinceEpoch,
      version: 1,
      headRevisionId: 'rev-1',
      ownedByMe: true,
      canTrash: true,
      canEdit: true,
      trashed: false,
      omitMd5: true,
    );
    _nodes[node.id] = node;
    return _nodeToEntry(node, name);
  }

  @override
  Future<RemoteEntry> uploadFile({
    required String parentId,
    required String name,
    required int totalSize,
    required Stream<List<int>> Function(int offset) openFromOffset,
    String? existingFileId,
    DateTime? modifiedTime,
    void Function(int sent, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (isCancelled?.call() == true) {
      throw const DriveException('Caricamento annullato', reason: 'cancelled');
    }

    final builder = BytesBuilder(copy: false);
    await for (final chunk in openFromOffset(0)) {
      if (isCancelled?.call() == true) {
        throw const DriveException('Caricamento annullato', reason: 'cancelled');
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    final modMs = (modifiedTime ?? _clock()).millisecondsSinceEpoch;

    if (existingFileId != null && existingFileId.isNotEmpty) {
      final existing = _nodes[existingFileId];
      if (existing == null || existing.trashed) {
        throw DriveException(
          'File non trovato: $existingFileId',
          statusCode: 404,
        );
      }
      existing
        ..name = name
        ..bytes = bytes
        ..modifiedMs = modMs
        ..version += 1
        ..headRevisionId = 'rev-${existing.version}';
      onProgress?.call(bytes.length, totalSize);
      return _nodeToEntry(existing, name);
    }

    final parent = _nodes[parentId];
    if (parent == null || parent.trashed) {
      throw DriveException(
        'Cartella padre non trovata: $parentId',
        statusCode: 404,
      );
    }

    final node = _MemoryNode(
      id: _allocId('file'),
      name: name,
      parentId: parentId,
      mimeType: 'application/octet-stream',
      bytes: bytes,
      modifiedMs: modMs,
      version: 1,
      headRevisionId: 'rev-1',
      ownedByMe: true,
      canTrash: true,
      canEdit: true,
      trashed: false,
      omitMd5: false,
    );
    _nodes[node.id] = node;
    onProgress?.call(bytes.length, totalSize);
    return _nodeToEntry(node, name);
  }

  @override
  Future<Stream<List<int>>> openDownload(
    String fileId, {
    int offset = 0,
  }) async {
    final node = _nodes[fileId];
    if (node == null || node.trashed) {
      throw DriveException('File non trovato: $fileId', statusCode: 404);
    }
    if (node.isGoogleDoc) {
      throw DriveException(
        'Documento Google non scaricabile direttamente: $fileId',
        statusCode: 403,
        reason: 'fileNotDownloadable',
      );
    }
    if (offset < 0 || offset > node.bytes.length) {
      throw DriveException(
        'Range non valido: offset $offset su ${node.bytes.length}',
        statusCode: 416,
      );
    }
    return Stream<List<int>>.value(
      List<int>.from(node.bytes.sublist(offset)),
    );
  }

  @override
  Future<void> trashFile(String fileId) async {
    final hook = onBeforeTrash;
    if (hook != null) {
      await hook(fileId);
    }
    final node = _nodes[fileId];
    if (node == null) {
      throw DriveException('File non trovato: $fileId', statusCode: 404);
    }
    if (!node.canTrash) {
      throw DriveException(
        'Permesso insufficiente per cestinare: $fileId',
        statusCode: 403,
        reason: 'insufficientFilePermissions',
      );
    }
    node.trashed = true;
  }

  @override
  Future<RemoteEntry> renameOrMove(
    String fileId, {
    String? newName,
    String? newParentId,
    String? oldParentId,
  }) async {
    final node = _nodes[fileId];
    if (node == null || node.trashed) {
      throw DriveException('File non trovato: $fileId', statusCode: 404);
    }
    if (newName != null) node.name = newName;
    if (newParentId != null && newParentId.isNotEmpty) {
      final parent = _nodes[newParentId];
      if (parent == null || parent.trashed) {
        throw DriveException(
          'Cartella destinazione non trovata: $newParentId',
          statusCode: 404,
        );
      }
      node.parentId = newParentId;
    }
    node.version += 1;
    node.headRevisionId = 'rev-${node.version}';
    return _nodeToEntry(node, node.name);
  }

  RemoteEntry _nodeToEntry(_MemoryNode node, String relPath) => RemoteEntry(
        id: node.id,
        relativePath: relPath,
        name: node.name,
        isDir: node.isDir,
        mimeType: node.mimeType,
        size: node.isDir || node.isGoogleDoc ? 0 : node.bytes.length,
        modifiedMs: node.modifiedMs,
        md5: node.omitMd5 || node.isDir || node.isGoogleDoc
            ? null
            : md5.convert(node.bytes).toString(),
        version: node.version,
        headRevisionId: node.headRevisionId,
        ownedByMe: node.ownedByMe,
        canTrash: node.canTrash,
        canEdit: node.canEdit,
        trashed: node.trashed,
      );
}
