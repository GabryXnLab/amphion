import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/path_utils.dart';

void main() {
  group('normalizeNfc', () {
    test('normalizza stringhe NFD nella corrispondente forma NFC', () {
      // "cafe\u0301" (NFD) -> "café" (NFC)
      const nfd = 'cafe\u0301';
      const nfc = 'caf\u00e9';

      expect(normalizeNfc(nfd), equals(nfc));
      expect(normalizeNfc(nfd).length, equals(4));
      expect(normalizeNfc(nfc), equals(nfc));
    });

    test('uniforma caratteri accentati misti in percorsi annidati', () {
      const nfd = 'documenti/citta\u0300/resoconto\u0300.txt';
      const nfc = 'documenti/citt\u00e0/resoconto\u0300.txt';
      expect(normalizeNfc(nfd), equals(normalizeNfc(nfc)));
    });
  });

  group('normalizeRelativePath', () {
    test('converte backslash, rimuove slash iniziali/finali e collassa //', () {
      expect(
        normalizeRelativePath(r'///foto\\2025//vacanze///img.jpg//'),
        equals('foto/2025/vacanze/img.jpg'),
      );
    });

    test('restituisce stringa vuota per radice o soli slash', () {
      expect(normalizeRelativePath(''), isEmpty);
      expect(normalizeRelativePath('/'), isEmpty);
      expect(normalizeRelativePath(r'\\\///'), isEmpty);
    });

    test('normalizza in NFC i segmenti del percorso', () {
      expect(
        normalizeRelativePath('Foto/e\u0301cole/nota.txt'),
        equals('Foto/\u00e9cole/nota.txt'),
      );
    });
  });

  group('isReservedAmphionPath', () {
    test('riconosce .amphion-trash, .amphion-sync.lock e prefissi .amphion-*', () {
      expect(isReservedAmphionPath('.amphion-trash'), isTrue);
      expect(isReservedAmphionPath('.amphion-trash/2026-01-01/a.jpg'), isTrue);
      expect(isReservedAmphionPath('.amphion-sync.lock'), isTrue);
      expect(isReservedAmphionPath('.amphion-meta.json'), isTrue);
    });

    test('riconosce segmenti .amphion-* annidati in sottocartelle', () {
      expect(isReservedAmphionPath('backup/dati/.amphion-trash/vecchio.bin'), isTrue);
      expect(isReservedAmphionPath('a/b/.amphion-sync.lock'), isTrue);
    });

    test('non segnala falsi positivi per nomi simili ma non riservati', () {
      expect(isReservedAmphionPath('amphion-trash/file.txt'), isFalse);
      expect(isReservedAmphionPath('.hidden/file.txt'), isFalse);
      expect(isReservedAmphionPath('note/.amphion'), isFalse);
      expect(isReservedAmphionPath(''), isFalse);
    });
  });

  group('isHiddenPath', () {
    test('rileva file e cartelle che iniziano con punto a qualsiasi livello', () {
      expect(isHiddenPath('.env'), isTrue);
      expect(isHiddenPath('.git/config'), isTrue);
      expect(isHiddenPath('foto/.thumbnails/cache.db'), isTrue);
      expect(isHiddenPath('.nomedia'), isTrue);
    });

    test('ignora file normali anche se contengono punti interni', () {
      expect(isHiddenPath('archivio.tar.gz'), isFalse);
      expect(isHiddenPath('cartella/documento.v1.2.pdf'), isFalse);
      expect(isHiddenPath(''), isFalse);
    });
  });

  group('hasIllegalAndroidChars', () {
    test('rileva tutti i caratteri illegali su Android/FAT', () {
      for (final ch in ['/', r'\', ':', '*', '?', '"', '<', '>', '|']) {
        expect(
          hasIllegalAndroidChars('file${ch}name.txt'),
          isTrue,
          reason: 'Carattere non rilevato: $ch',
        );
      }
    });

    test('accetta nomi file validi con spazi, punti e unicode', () {
      expect(hasIllegalAndroidChars('Foto vacanza 2026 (città).jpg'), isFalse);
      expect(hasIllegalAndroidChars('archivio.tar.gz'), isFalse);
    });
  });

  group('conflictRenamePath', () {
    final fixedNow = DateTime(2026, 12, 26, 9, 5, 7);

    test('formatta correttamente un file con estensione singola', () {
      expect(
        conflictRenamePath('docs/nota.txt', fixedNow),
        equals('docs/nota (conflict 2026-12-26 090507).txt'),
      );
    });

    test('gestisce file senza estensione e dotfile', () {
      expect(
        conflictRenamePath('README', fixedNow),
        equals('README (conflict 2026-12-26 090507)'),
      );
      expect(
        conflictRenamePath('config/.env', fixedNow),
        equals('config/.env (conflict 2026-12-26 090507)'),
      );
    });

    test('preserva estensioni composte (.tar.gz, .tar.xz, .tar.bz2)', () {
      expect(
        conflictRenamePath('backup/sito.tar.gz', fixedNow),
        equals('backup/sito (conflict 2026-12-26 090507).tar.gz'),
      );
      expect(
        conflictRenamePath('backup/log.tar.xz', fixedNow),
        equals('backup/log (conflict 2026-12-26 090507).tar.xz'),
      );
      expect(
        conflictRenamePath('backup/dati.tar.bz2', fixedNow),
        equals('backup/dati (conflict 2026-12-26 090507).tar.bz2'),
      );
    });

    test('aggiunge il contatore quando counter > 1', () {
      expect(
        conflictRenamePath('foto.jpg', fixedNow, counter: 1),
        equals('foto (conflict 2026-12-26 090507).jpg'),
      );
      expect(
        conflictRenamePath('foto.jpg', fixedNow, counter: 2),
        equals('foto (conflict 2026-12-26 090507) (2).jpg'),
      );
      expect(
        conflictRenamePath('backup/archivio.tar.gz', fixedNow, counter: 3),
        equals('backup/archivio (conflict 2026-12-26 090507) (3).tar.gz'),
      );
    });
  });

  group('pathsOverlap', () {
    test('rileva uguaglianza e contenimento case-insensitive', () {
      expect(pathsOverlap('DCIM/Camera', 'dcim/camera'), isTrue);
      expect(pathsOverlap('DCIM', 'dcim/Camera/2026'), isTrue);
      expect(pathsOverlap('dcim/Camera/2026', 'DCIM'), isTrue);
    });

    test('non segnala sovrapposizione per prefissi parziali o percorsi vuoti', () {
      expect(pathsOverlap('DCIM', 'DCIM2'), isFalse);
      expect(pathsOverlap('docs/a', 'docs/ab'), isFalse);
      expect(pathsOverlap('', 'DCIM'), isFalse);
    });
  });

  group('foldKey', () {
    test('normalizza NFC, slash e case in modo coerente', () {
      const nfdPath = '///Documenti/Cafe\u0301/Nota.TXT//';
      const nfcPath = 'documenti/caf\u00e9/nota.txt';
      expect(foldKey(nfdPath), equals(foldKey(nfcPath)));
      expect(foldKey(nfdPath), equals(nfcPath));
    });
  });
}
