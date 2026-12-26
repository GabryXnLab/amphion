import 'package:unorm_dart/unorm_dart.dart' as unorm;

const _illegalAndroidChars = ['/', r'\', ':', '*', '?', '"', '<', '>', '|'];

const _compoundExtensions = [
  '.tar.gz',
  '.tar.xz',
  '.tar.bz2',
];

/// Normalizza una stringa in Unicode NFC (coerente tra Android, macOS e Drive).
String normalizeNfc(String input) => unorm.nfc(input);

/// Normalizza un percorso relativo: `/` come separatore, nessuno `/` iniziale o
/// finale, sequenze `//` collassate e normalizzazione Unicode NFC.
String normalizeRelativePath(String raw) {
  var value = raw.replaceAll(r'\', '/');
  value = value.replaceAll(RegExp(r'/+'), '/');
  while (value.startsWith('/')) {
    value = value.substring(1);
  }
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  if (value.isEmpty) return '';
  return normalizeNfc(value);
}

/// Vero se qualunque segmento del percorso inizia con `.amphion-` (riservato a
/// cestino, metadati e file temporanei interni).
bool isReservedAmphionPath(String relativePath) {
  final normalized = normalizeRelativePath(relativePath);
  if (normalized.isEmpty) return false;
  for (final segment in normalized.split('/')) {
    if (segment.startsWith('.amphion-')) return true;
  }
  return false;
}

/// Vero se qualunque segmento del percorso inizia con `.`.
bool isHiddenPath(String relativePath) {
  final normalized = normalizeRelativePath(relativePath);
  if (normalized.isEmpty) return false;
  for (final segment in normalized.split('/')) {
    if (segment.startsWith('.')) return true;
  }
  return false;
}

/// Vero se il nome file contiene caratteri illegali su filesystem Android/FAT.
bool hasIllegalAndroidChars(String name) {
  for (final ch in _illegalAndroidChars) {
    if (name.contains(ch)) return true;
  }
  return false;
}

/// Chiave case-insensitive e normalizzata NFC per rilevare collisioni su Android.
String foldKey(String relativePath) =>
    normalizeNfc(normalizeRelativePath(relativePath)).toLowerCase();

/// Vero se due percorsi coincidono o uno è contenuto nell'altro (case-insensitive).
bool pathsOverlap(String a, String b) {
  final ka = foldKey(a);
  final kb = foldKey(b);
  if (ka.isEmpty || kb.isEmpty) return false;
  if (ka == kb) return true;
  return ka.startsWith('$kb/') || kb.startsWith('$ka/');
}

/// Genera un percorso di rinomina per conflitto nel formato:
/// `dir/nome (conflict YYYY-MM-DD HHmmss).ext` (oppure `... (2).ext` se [counter] > 1).
///
/// Gestisce file senza estensione e doppie estensioni comuni (`.tar.gz`,
/// `.tar.xz`, `.tar.bz2`).
String conflictRenamePath(
  String relativePath,
  DateTime now, {
  int counter = 0,
}) {
  final normalized = normalizeRelativePath(relativePath);
  final lastSlash = normalized.lastIndexOf('/');
  final dir = lastSlash == -1 ? '' : normalized.substring(0, lastSlash);
  final fileName =
      lastSlash == -1 ? normalized : normalized.substring(lastSlash + 1);

  final (stem, ext) = _splitFileName(fileName);
  final stamp = _formatTimestamp(now);
  final suffix = counter > 1 ? ' ($counter)' : '';
  final renamed = '$stem (conflict $stamp)$suffix$ext';
  return dir.isEmpty ? renamed : '$dir/$renamed';
}

(String, String) _splitFileName(String fileName) {
  final lower = fileName.toLowerCase();
  for (final ext in _compoundExtensions) {
    if (lower.endsWith(ext) && fileName.length > ext.length) {
      final idx = fileName.length - ext.length;
      return (fileName.substring(0, idx), fileName.substring(idx));
    }
  }
  final lastDot = fileName.lastIndexOf('.');
  // Un punto in posizione 0 identifica un dotfile senza estensione (es. `.env`).
  if (lastDot <= 0) {
    return (fileName, '');
  }
  return (fileName.substring(0, lastDot), fileName.substring(lastDot));
}

String _formatTimestamp(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
      '${two(dt.hour)}${two(dt.minute)}${two(dt.second)}';
}
