# Amphion

App Flutter/Dart per la sincronizzazione bidirezionale **dispositivo ↔ Google Drive**, ispirata alle funzionalità di DriveSync / FolderSync e al design system di **Kagami** (font `Figtree`, `lucide_icons_flutter`, Material 3 scuro/chiaro).

## Funzionalità principali

- **7 modalità di sincronizzazione per coppia**: `twoWay`, `uploadOnly`, `uploadThenDelete`, `downloadOnly`, `downloadThenDelete`, `uploadMirror`, `downloadMirror`.
- **Motore a 3 vie su Drift/SQLite**: stato base locale e remoto separati, confronto `md5Checksum` + `size` + fallback `modifiedTime` (±2s per FAT32/FUSE), prevenzione echi, correlazione rename/spostamenti per `driveFileId`, rilevazione collisioni case-insensitive e normalizzazione NFC.
- **Sicurezza anti-perdita dati**:
  - scansione radice a 3 stati (`present` / `absent` / `unknown`);
  - file filtrati/esclusi (`.nomedia`, pattern glob/regex, nascosti, dimensione) marcati `excluded`, mai eliminati;
  - kill switch automatico sulle cancellazioni massive;
  - cestino locale `.amphion-trash/` (con `.nomedia` interno) e cestino remoto `trashed = true` con verifica `canTrash`/`ownedByMe`;
  - esclusione hard-coded di `.amphion-*` indipendentemente dai filtri;
  - ri-verifica race-safe prima di eliminare in `uploadThenDelete` / `downloadThenDelete`;
  - anteprima **dry-run** completa e opzione **Assume identical** al primo avvio.
- **Strategie conflitto**: `keepBoth` (default sicuro), `keepNewest`, `keepLargest`, `skip`, `ask` (risoluzione manuale dalla tab Attività).
- **Client Google Drive v3 puro `dart:io`**: BFS per `driveFolderId`, multipart e resumable upload a chunk (`308 Resume Incomplete`), download atomico `.part` con verifica MD5, retry con backoff esponenziale (escludendo `storageQuotaExceeded`).
- **Background Android 11–16**: `WorkManager` (`2.10.2`) con worker globale unico e `ForegroundInfo(dataSync)`, `FlutterEngine` headless, `drift` con `shareAcrossIsolates: true` + `WAL`.

## Setup OAuth Google (Android)

Per usare Google Sign-In reale su Android:
1. Aggiungere `android/app/google-services.json` (fuori da git) dal progetto Google Cloud / Firebase.
2. Registrare l'impronta SHA-1 del keystore (`android/key.properties`, fuori da git) nella console Google Cloud.
3. Abilitare la **Google Drive API**.
4. Nota: lo scope `https://www.googleapis.com/auth/drive` è *restricted*. Con app in modalità **Testing** su Google Cloud, il consenso scade ogni 7 giorni (l'app mostra `needsReauth` e invita a ricollegare l'account).

## Distribuzione

`MANAGE_EXTERNAL_STORAGE` garantisce prestazioni native via `java.io.File` (es. sincronizzazione cartelle `Music/`, `Documents/`, `DCIM/`). È pensata per sideload / uso personale / F-Droid (su Google Play lo storage "All Files Access" richiede approvazione dedicata).

## Comandi

```bash
export PATH="$HOME/sdk/flutter/bin:$PATH"
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --debug
```
