import 'models.dart';
import 'path_utils.dart';

/// Valutatore compilato di [SyncFilter] per file locali e remoti.
class PathFilter {
  PathFilter(this.filter)
      : _includePatterns =
            filter.includePatterns.map(_compilePattern).whereType<RegExp>().toList(),
        _excludePatterns =
            filter.excludePatterns.map(_compilePattern).whereType<RegExp>().toList(),
        _includeExts = filter.includeExtensions
            .map(_normalizeExtension)
            .where((e) => e.isNotEmpty)
            .toSet(),
        _excludeExts = filter.excludeExtensions
            .map(_normalizeExtension)
            .where((e) => e.isNotEmpty)
            .toSet();

  /// Configurazione originale del filtro.
  final SyncFilter filter;

  final List<RegExp> _includePatterns;
  final List<RegExp> _excludePatterns;
  final Set<String> _includeExts;
  final Set<String> _excludeExts;

  /// Vero se la voce deve essere esclusa dalla sincronizzazione.
  bool isExcluded(
    String relativePath, {
    required bool isDir,
    int? sizeBytes,
    String? mimeType,
    Set<String> nomediaDirs = const {},
  }) =>
      filterReason(
        relativePath,
        isDir: isDir,
        sizeBytes: sizeBytes,
        mimeType: mimeType,
        nomediaDirs: nomediaDirs,
      ) !=
      null;

  /// Restituisce il motivo testuale dell'esclusione, oppure `null` se inclusa.
  String? filterReason(
    String relativePath, {
    required bool isDir,
    int? sizeBytes,
    String? mimeType,
    Set<String> nomediaDirs = const {},
  }) {
    final normalized = normalizeRelativePath(relativePath);
    if (normalized.isEmpty) return null;

    // 1. I percorsi interni di Amphion sono sempre esclusi.
    if (isReservedAmphionPath(normalized)) {
      return 'Percorso riservato Amphion (.amphion-*)';
    }

    // 2. Documenti nativi Google (escluse le cartelle).
    if (filter.skipGoogleDocs &&
        mimeType != null &&
        mimeType.startsWith('application/vnd.google-apps.') &&
        mimeType != 'application/vnd.google-apps.folder') {
      return 'Documento nativo Google non sincronizzabile';
    }

    // 3. Cartelle marcate con `.nomedia` o discendenti di esse.
    if (filter.respectNomedia && nomediaDirs.isNotEmpty) {
      if (_isUnderNomedia(normalized, isDir: isDir, nomediaDirs: nomediaDirs)) {
        return 'Cartella esclusa da .nomedia';
      }
    }

    // 4. File e cartelle nascosti.
    if (filter.skipHidden && isHiddenPath(normalized)) {
      return 'Percorso nascosto';
    }

    final fileName = _baseName(normalized);

    // 5. Pattern di esclusione espliciti (ha priorità sull'inclusione).
    if (_matchesAny(_excludePatterns, normalized, fileName)) {
      return 'Escluso da pattern';
    }

    // 6. Pattern di inclusione (se presenti, la voce deve soddisfarne almeno uno).
    if (_includePatterns.isNotEmpty && !isDir) {
      if (!_matchesAny(_includePatterns, normalized, fileName)) {
        return 'Non corrisponde ai pattern di inclusione';
      }
    }

    if (!isDir) {
      final ext = _extractExtension(fileName);

      // 7. Estensioni escluse/incluse (case-insensitive, senza punto).
      if (_excludeExts.isNotEmpty && ext.isNotEmpty && _excludeExts.contains(ext)) {
        return 'Estensione esclusa (.$ext)';
      }
      if (_includeExts.isNotEmpty && (ext.isEmpty || !_includeExts.contains(ext))) {
        return 'Estensione non inclusa';
      }

      // 8. Limiti di dimensione (solo per file).
      if (sizeBytes != null) {
        if (filter.minSizeBytes != null && sizeBytes < filter.minSizeBytes!) {
          return 'Dimensione inferiore al minimo';
        }
        if (filter.maxSizeBytes != null && sizeBytes > filter.maxSizeBytes!) {
          return 'Dimensione superiore al massimo';
        }
      }
    }

    return null;
  }

  static bool _isUnderNomedia(
    String normalized, {
    required bool isDir,
    required Set<String> nomediaDirs,
  }) {
    final normalizedDirs = nomediaDirs.map(normalizeRelativePath).toSet();
    if (isDir && normalizedDirs.contains(normalized)) return true;

    final segments = normalized.split('/');
    final maxLen = isDir ? segments.length : segments.length - 1;
    var prefix = '';
    for (var i = 0; i < maxLen; i++) {
      prefix = i == 0 ? segments[i] : '$prefix/${segments[i]}';
      if (normalizedDirs.contains(prefix)) return true;
    }
    return false;
  }

  static bool _matchesAny(
    List<RegExp> patterns,
    String fullPath,
    String fileName,
  ) {
    for (final rx in patterns) {
      if (rx.hasMatch(fullPath) || rx.hasMatch(fileName)) return true;
    }
    return false;
  }

  static String _baseName(String normalized) {
    final idx = normalized.lastIndexOf('/');
    return idx == -1 ? normalized : normalized.substring(idx + 1);
  }

  static String _normalizeExtension(String raw) {
    var trimmed = raw.trim().toLowerCase();
    while (trimmed.startsWith('.')) {
      trimmed = trimmed.substring(1);
    }
    return trimmed;
  }

  static String _extractExtension(String fileName) {
    final idx = fileName.lastIndexOf('.');
    if (idx <= 0 || idx == fileName.length - 1) return '';
    return fileName.substring(idx + 1).toLowerCase();
  }

  static RegExp? _compilePattern(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.startsWith('re:')) {
      final expr = trimmed.substring(3);
      if (expr.isEmpty) return null;
      try {
        return RegExp(expr, caseSensitive: false);
      } on FormatException {
        return null;
      }
    }

    final normalized = normalizeRelativePath(trimmed);
    final buffer = StringBuffer('^');
    for (var i = 0; i < normalized.length; i++) {
      final ch = normalized[i];
      if (ch == '*') {
        final isDouble = i + 1 < normalized.length && normalized[i + 1] == '*';
        if (isDouble) {
          buffer.write('.*');
          i++;
          // Consuma lo `/` opzionale dopo `**` così `**/a` combacia anche con `a`.
          if (i + 1 < normalized.length && normalized[i + 1] == '/') {
            buffer.write('(?:/|)');
            i++;
          }
        } else {
          buffer.write('[^/]*');
        }
      } else if (ch == '?') {
        buffer.write('[^/]');
      } else {
        buffer.write(RegExp.escape(ch));
      }
    }
    buffer.write(r'$');
    return RegExp(buffer.toString(), caseSensitive: false);
  }
}
