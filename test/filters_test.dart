import 'package:flutter_test/flutter_test.dart';
import 'package:amphion/src/core/filters.dart';
import 'package:amphion/src/core/models.dart';

void main() {
  group('PathFilter - percorsi riservati Amphion', () {
    test('esclude sempre .amphion-* anche con skipHidden: false', () {
      final filter = PathFilter(const SyncFilter(skipHidden: false));

      expect(
        filter.isExcluded('.amphion-trash', isDir: true),
        isTrue,
      );
      expect(
        filter.isExcluded('.amphion-trash/2026-12-26/foto.jpg', isDir: false),
        isTrue,
      );
      expect(
        filter.isExcluded('.amphion-sync.lock', isDir: false),
        isTrue,
      );
      expect(
        filter.isExcluded('sottocartella/.amphion-tmp/dati.bin', isDir: false),
        isTrue,
      );
      expect(
        filter.filterReason('.amphion-sync.lock', isDir: false),
        contains('.amphion-*'),
      );
    });
  });

  group('PathFilter - documenti nativi Google', () {
    test('esclude Google Docs e shortcut con skipGoogleDocs: true', () {
      final filter = PathFilter(const SyncFilter(skipGoogleDocs: true));

      expect(
        filter.isExcluded(
          'Relazione',
          isDir: false,
          mimeType: 'application/vnd.google-apps.document',
        ),
        isTrue,
      );
      expect(
        filter.isExcluded(
          'Collegamento',
          isDir: false,
          mimeType: 'application/vnd.google-apps.shortcut',
        ),
        isTrue,
      );
    });

    test('non esclude mai le cartelle Google Drive', () {
      final filter = PathFilter(const SyncFilter(skipGoogleDocs: true));

      expect(
        filter.isExcluded(
          'Progetti',
          isDir: true,
          mimeType: 'application/vnd.google-apps.folder',
        ),
        isFalse,
      );
    });

    test('consente i documenti Google quando skipGoogleDocs: false', () {
      final filter = PathFilter(const SyncFilter(skipGoogleDocs: false));

      expect(
        filter.isExcluded(
          'Relazione',
          isDir: false,
          mimeType: 'application/vnd.google-apps.document',
        ),
        isFalse,
      );
    });
  });

  group('PathFilter - cartelle .nomedia', () {
    test('esclude file, sottocartelle e la stessa cartella marcata', () {
      final filter = PathFilter(const SyncFilter(respectNomedia: true));
      final nomediaDirs = {'media/privati'};

      expect(
        filter.isExcluded(
          'media/privati',
          isDir: true,
          nomediaDirs: nomediaDirs,
        ),
        isTrue,
      );
      expect(
        filter.isExcluded(
          'media/privati/foto.jpg',
          isDir: false,
          nomediaDirs: nomediaDirs,
        ),
        isTrue,
      );
      expect(
        filter.isExcluded(
          'media/privati/album/img.png',
          isDir: false,
          nomediaDirs: nomediaDirs,
        ),
        isTrue,
      );
      expect(
        filter.isExcluded(
          'media/pubblici/foto.jpg',
          isDir: false,
          nomediaDirs: nomediaDirs,
        ),
        isFalse,
      );
    });

    test('ignora .nomedia quando respectNomedia: false', () {
      final filter = PathFilter(const SyncFilter(respectNomedia: false));

      expect(
        filter.isExcluded(
          'media/privati/foto.jpg',
          isDir: false,
          nomediaDirs: const {'media/privati'},
        ),
        isFalse,
      );
    });
  });

  group('PathFilter - file nascosti', () {
    test('rispetta skipHidden per file e cartelle che iniziano con punto', () {
      final strict = PathFilter(const SyncFilter(skipHidden: true));
      final permissive = PathFilter(const SyncFilter(skipHidden: false));

      expect(strict.isExcluded('.cache', isDir: true), isTrue);
      expect(strict.isExcluded('note/.secret.txt', isDir: false), isTrue);
      expect(permissive.isExcluded('.cache', isDir: true), isFalse);
      expect(permissive.isExcluded('note/.secret.txt', isDir: false), isFalse);
    });
  });

  group('PathFilter - estensioni e dimensioni', () {
    test('applica includeExtensions ed excludeExtensions in modo case-insensitive', () {
      final filter = PathFilter(
        const SyncFilter(
          includeExtensions: ['.jpg', 'PNG'],
          excludeExtensions: ['tmp', 'png'],
        ),
      );

      expect(filter.isExcluded('foto/a.JPG', isDir: false), isFalse);
      expect(filter.isExcluded('foto/b.png', isDir: false), isTrue);
      expect(filter.isExcluded('foto/c.pdf', isDir: false), isTrue);
      expect(filter.isExcluded('foto/senza_ext', isDir: false), isTrue);
      // Le cartelle non sono filtrate per estensione.
      expect(filter.isExcluded('foto', isDir: true), isFalse);
    });

    test('applica minSizeBytes e maxSizeBytes in modo inclusivo sui file', () {
      final filter = PathFilter(
        const SyncFilter(
          minSizeBytes: 100,
          maxSizeBytes: 1000,
        ),
      );

      expect(filter.isExcluded('a.bin', isDir: false, sizeBytes: 99), isTrue);
      expect(filter.isExcluded('a.bin', isDir: false, sizeBytes: 100), isFalse);
      expect(filter.isExcluded('a.bin', isDir: false, sizeBytes: 1000), isFalse);
      expect(filter.isExcluded('a.bin', isDir: false, sizeBytes: 1001), isTrue);
      expect(filter.isExcluded('dir', isDir: true, sizeBytes: 0), isFalse);
    });
  });

  group('PathFilter - pattern glob e regex', () {
    test('supporta wildcard *, ** e ?', () {
      final filter = PathFilter(
        const SyncFilter(
          includePatterns: ['**/*.jpg', 'note_?.txt'],
          excludePatterns: ['**/tmp/**', 'scarto_*.jpg'],
        ),
      );

      expect(filter.isExcluded('foto.jpg', isDir: false), isFalse);
      expect(filter.isExcluded('a/b/c/vacanza.jpg', isDir: false), isFalse);
      expect(filter.isExcluded('note_1.txt', isDir: false), isFalse);
      expect(filter.isExcluded('note_12.txt', isDir: false), isTrue);
      expect(filter.isExcluded('a/tmp/b/foto.jpg', isDir: false), isTrue);
      expect(filter.isExcluded('scarto_01.jpg', isDir: false), isTrue);
    });

    test('supporta espressioni regolari con prefisso re:', () {
      final filter = PathFilter(
        const SyncFilter(
          excludePatterns: [r're:^backup-\d{4}\.zip$'],
        ),
      );

      expect(filter.isExcluded('backup-2026.zip', isDir: false), isTrue);
      expect(filter.isExcluded('BACKUP-2025.ZIP', isDir: false), isTrue);
      expect(filter.isExcluded('backup-new.zip', isDir: false), isFalse);
    });

    test('ignora regex malformate senza lanciare eccezioni', () {
      final filter = PathFilter(
        const SyncFilter(
          excludePatterns: ['re:[non-chiuso'],
        ),
      );

      expect(filter.isExcluded('file.txt', isDir: false), isFalse);
    });
  });
}
