<p align="center">
  <img src="assets/icon/amphion_icon.svg" width="140" alt="Icona di Amphion">
</p>

<h1 align="center">Amphion</h1>

<p align="center">
  <strong>Sincronizzazione bidirezionale tra dispositivo e Google Drive, come uno specchio.<br>
  Sicura per design, guidata da Hestia, costruita in Flutter.</strong>
</p>

<p align="center">
  <a href="https://github.com/GabryXnLab/amphion/releases/latest"><img alt="Ultima release" src="https://img.shields.io/github/v/release/GabryXnLab/amphion?style=flat-square&label=release&color=ef4444"></a>
  <a href="https://github.com/GabryXnLab/amphion/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/GabryXnLab/amphion/ci.yml?branch=main&style=flat-square&label=CI"></a>
  <img alt="Android APK" src="https://img.shields.io/badge/Android-APK-3DDC84?style=flat-square&logo=android&logoColor=white">
  <img alt="Flutter 3.47" src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white">
  <img alt="Hestia" src="https://img.shields.io/badge/backend-Hestia-6366F1?style=flat-square">
</p>

<p align="center">
  <a href="#scaricare-e-installare"><b>Scarica</b></a> ·
  <a href="#funzionalità"><b>Funzionalità</b></a> ·
  <a href="#come-funziona"><b>Come funziona</b></a> ·
  <a href="#hestia-e-google-drive"><b>Hestia e Drive</b></a> ·
  <a href="#compilare-da-sé"><b>Compilare</b></a> ·
  <a href="#architettura"><b>Architettura</b></a>
</p>

---

**Amphion** è un'app Flutter/Dart per Android che sincronizza in modo bidirezionale e controllato le cartelle del dispositivo con **Google Drive**. Unisce le funzionalità dei classici strumenti di sync (7 modalità, filtri, conflitti, esecuzione in background) a un motore a 3 vie progettato per non perdere dati, a un client Drive v3 puro `dart:io` e al backup delle routine per dispositivo su **Hestia**.

L'interfaccia riprende il design system di **Kagami** (Material 3, carattere `Figtree`, sole icone `lucide_icons_flutter`) ed è interamente in italiano.

## Perché Amphion

- **7 modalità per ogni coppia.** Bidirezionale, solo caricamento o scaricamento, carica/scarica con rimozione verificata dopo MD5, oppure mirror esatto verso Drive o verso il dispositivo.
- **Motore a 3 vie su Drift/SQLite.** Stato base locale e remoto salvati separatamente (`baseLocal*` e `baseRemote*`), così Amphion distingue un'aggiunta da una modifica o una cancellazione ed evita echi tra una run e l'altra.
- **Zero perdite dati per design.** Scansione della radice a 3 stati (`present` / `absent` / `unknown`): se una cartella è temporaneamente illeggibile o smontata, non viene mai scambiata per vuota. A questo si aggiungono il **kill switch** automatico sulle cancellazioni massive e la ri-verifica prima di eliminare nei modi *then delete*.
- **Cestino sicuro, mai distruzione silenziosa.** Le eliminazioni locali vanno in `.amphion-trash/` (con `.nomedia` interno) e quelle remote usano `trashed = true` controllando `canTrash`/`ownedByMe`.
- **Prefisso `.amphion-*` escluso hard-coded.** File di lavoro e cestino di Amphion sono sempre ignorati, indipendentemente dai filtri configurati dall'utente.
- **Client Google Drive v3 puro `dart:io`.** Scansione BFS per `driveFolderId`, upload multipart e **resumable chunked (`308 Resume Incomplete`)**, download atomico su `.part` con verifica MD5 e retry con backoff esponenziale (escludendo `storageQuotaExceeded`).
- **Routine per dispositivo su Hestia.** Le configurazioni delle coppie possono essere salvate e ripristinate per singolo `device_id` tramite Hestia (`amphion_device_routines`), senza includere segreti né `startPageToken`.
- **UI Material 3 curata e leggibile.** Tema scuro e chiaro con `Figtree` e `Lucide`, quattro schede essenziali e anteprima *dry-run* prima di toccare i file.

## Funzionalità

Quattro destinazioni nella barra inferiore: **Home**, **Coppie**, **Attività** (con badge dei conflitti aperti) e **Impostazioni**. Durante una sincronizzazione attiva compare in alto un banner di avanzamento con azione **Annulla**.

### Le 7 modalità di sincronizzazione

| Modalità | Chiave | Comportamento | Eliminazioni |
| :--- | :--- | :--- | :--- |
| **Bidirezionale** | `twoWay` | Mantiene allineate entrambe le cartelle su creazioni, modifiche e cancellazioni | Propagate da entrambi i lati (protette da cestino e kill switch) |
| **Solo caricamento** | `uploadOnly` | Carica file nuovi o modificati dal dispositivo verso Drive | Nessuna eliminazione |
| **Carica e rimuovi locale** | `uploadThenDelete` | Carica su Drive e rimuove la copia locale solo a verifica MD5 riuscita | Solo locale, dopo upload verificato e ri-controllo race-safe |
| **Solo scaricamento** | `downloadOnly` | Scarica file nuovi o modificati da Drive verso il dispositivo | Nessuna eliminazione |
| **Scarica e rimuovi remoto** | `downloadThenDelete` | Scarica in locale e rimuove la copia su Drive solo a verifica MD5 riuscita | Solo remoto (cestino), dopo download verificato |
| **Mirror verso Drive** | `uploadMirror` | Rende Drive una copia esatta della cartella locale | Elimina su Drive ciò che non esiste in locale |
| **Mirror verso dispositivo** | `downloadMirror` | Rende la cartella locale una copia esatta di Drive | Elimina in locale ciò che non esiste su Drive |

### Rilevamento modifiche e conflitti

- Confronto basato su **`md5Checksum`**, dimensione e timestamp di modifica con **tolleranza ±2 s** per file system FAT32/FUSE.
- **Normalizzazione Unicode NFC** sui percorsi relativi e rilevazione delle **collisioni case-insensitive**.
- **Correlazione di rinomina e spostamento** tramite `driveFileId` indicizzato in SQLite.
- **5 strategie di conflitto** per coppia:
  - `keepBoth` (*Mantieni entrambi*, default sicuro): rinomina una delle due copie con data/ora e conserva entrambe.
  - `keepNewest` (*Mantieni il più recente*): vince la versione con timestamp di modifica successivo.
  - `keepLargest` (*Mantieni il più grande*): vince la versione con dimensione maggiore.
  - `skip` (*Salta*): lascia entrambi i file invariati fino al prossimo intervento.
  - `ask` (*Chiedi ogni volta*): mette il conflitto in coda nella scheda **Attività** per la scelta manuale.

### Sicurezza e filtri

- **Filtri per coppia**: rispetto di `.nomedia` (`respectNomedia`), esclusione file nascosti (`skipHidden`), esclusione documenti nativi Google Docs/Sheets/Slides (`skipGoogleDocs`), pattern glob o regex (`re:`) di inclusione/esclusione, estensioni e dimensione minima/massima.
- I file esclusi vengono marcati come `excluded` e **non vengono mai eliminati**.
- **Cestino locale** `.amphion-trash/` (con file `.nomedia` per non inquinare galleria e lettori multimediali) e ritenzione configurabile (`trashRetentionDays`, default 30 giorni).
- **Kill switch** automatico sulle cancellazioni massive: soglia assoluta (`maxDeleteCount`, default 25) e percentuale (`maxDeletePercent`, default 50%).
- **Anteprima dry-run** completa del piano prima dell'esecuzione reale.
- Opzione ***Assume identical*** al primo avvio per allineare la base di coppie già copiate manualmente senza ritrasferirle.

### Automazione in background

- Su Android 11–16 usa **`WorkManager 2.10.2`** (`SyncWorker.kt`, `SyncScheduler.kt`) con `SystemForegroundService` di tipo **`dataSync`** (gestione corretta di `onTimeout` per la quota `dataSync` 6h/24h su Android 15/16).
- **Vincoli per coppia**: solo Wi-Fi (`wifiOnly`), solo in carica (`chargingOnly`), batteria minima (`minBatteryPercent`), intervallo periodico (`intervalMinutes`).
- **Lock esclusivo** atomico in-process + file `.lock` in `<appSupportDir>/locks` (mai dentro la cartella sincronizzata), per evitare corse tra UI e `FlutterEngine` headless.
- Azione **Annulla** immediata dal banner di avanzamento.

### Account Hestia e Google Drive

- **Account Hestia**: accesso principale con **email e password** (con registrazione, recupero password e verifica OTP via GoTrue) oppure accesso secondario con **«Continua con Google»** (ID token).
- **Backup routine per dispositivo**: esportazione/ripristino delle coppie in `public.amphion_device_routines`, usando lo stesso JSON portabile di `config_backup.dart` (rimappando `accountEmail` sull'account locale).
- **Google Drive separato**: l'autenticazione Drive usa `google_sign_in` v7 via `GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes` (token tenuto solo in memoria per ~45 minuti, mai salvato su disco come finto refresh token) e serve per navigare le cartelle e sincronizzare i file.

## Come funziona

```mermaid
flowchart LR
  local["Dispositivo<br/>cartella locale<br/>(.amphion-trash)"]
  engine["SyncEngine<br/>planner.dart · filtri · kill switch"]
  db[("Drift / SQLite WAL<br/>stato base a 3 vie<br/>conflitti · storico")]
  driveClient["DriveClient<br/>dart:io puro<br/>resumable 308 · MD5"]
  gdrive[("Google Drive API v3<br/>trashed = true")]
  hestia[("Hestia<br/>GoTrue + PostgREST<br/>amphion_device_routines")]

  local <-->|"scansione 3 stati<br/>present/absent/unknown"| engine
  engine <-->|"lettura / commit base"| db
  engine <-->|"piano azioni"| driveClient
  driveClient <-->|"HTTPS · chunked upload<br/>download .part"| gdrive
  hestia <-->|"login · backup e ripristino<br/>routine per device_id"| engine
```

## Scaricare e installare

Quando pubblicati, gli APK firmati e il file degli SHA-256 saranno disponibili nelle **[Releases](https://github.com/GabryXnLab/amphion/releases/latest)**.

| File | Per chi |
| :--- | :--- |
| `amphion-<versione>-arm64-v8a.apk` | Quasi ogni telefono Android dal 2017 in poi. **Nel dubbio, questo.** |
| `amphion-<versione>-armeabi-v7a.apk` | Telefoni a 32 bit, vecchi o economici |
| `amphion-<versione>-x86_64.apk` | Emulatori e tablet con processore Intel |
| `amphion-<versione>-universal.apk` | Tutte e tre le architetture in un unico file, più pesante |

> **Nota su `MANAGE_EXTERNAL_STORAGE`:** Amphion richiede l'accesso a tutti i file per leggere e sincronizzare con prestazioni native (`java.io.File`) cartelle come `Music/`, `Documents/` o `DCIM/`. L'app è pensata per **sideload, uso personale o F-Droid**: su Google Play il permesso "All Files Access" è soggetto ad approvazione dedicata.

### Verificare il download

```bash
sha256sum -c amphion-<versione>.sha256 --ignore-missing
```

### Cosa esce dal telefono

- **Niente pubblicità, niente analytics, niente telemetria.**
- **Google Drive**: contattato direttamente dal dispositivo con il tuo access token in memoria (solo per elencare, caricare, scaricare o cestinare i file delle coppie configurate).
- **Hestia** (solo se configurato in build e se effettui il login): scambia autenticazione e backup JSON delle routine del dispositivo (senza credenziali Google né `startPageToken`).

## Hestia e Google Drive

### Tabella `public.amphion_device_routines`

Il backend Hestia espone tramite PostgREST la tabella `/rest/v1/amphion_device_routines` con chiave univoca `(user_id, device_id)` e **Row Level Security (RLS)** per proprietario, così ogni utente legge, aggiorna ed elimina solo le proprie righe:

| Colonna | Tipo | Descrizione |
| :--- | :--- | :--- |
| `user_id` | `uuid` | Proprietario della riga (vincolo RLS su `auth.uid()`) |
| `device_id` | `text` | UUID v4 stabile del dispositivo |
| `device_name` | `text` | Nome leggibile del dispositivo |
| `pair_count` | `integer` | Numero di coppie nel backup |
| `pairs_json` | `jsonb` | Esportazione portabile delle coppie (senza segreti né `startPageToken`) |
| `updated_at` | `timestamptz` | Data/ora UTC dell'ultimo aggiornamento |

### Setup OAuth Google (Android)

1. Copia `android/app/google-services.json` (fuori da git) dal tuo progetto Google Cloud / Firebase. Senza questo file l'app compila comunque, ma Google Sign-In resta spento.
2. Configura la firma di release in `android/key.properties` (fuori da git) e registra l'impronta **SHA-1** del keystore nella console Google Cloud.
3. Abilita la **Google Drive API**.
4. **Attenzione allo scope *restricted*:** `https://www.googleapis.com/auth/drive` è uno scope riservato. Se la schermata di consenso OAuth è in modalità **Testing**, l'autorizzazione scade ogni **7 giorni**: in quel caso Amphion imposta `needsReauth = true` sull'account e invita a ricollegarlo.

## Compilare da sé

I `--dart-define` sono tutti opzionali; senza, l'app compila comunque in modalità locale/offline.

| Flag `--dart-define` | Effetto |
| :--- | :--- |
| `BACKEND_URL` | URL base dell'istanza Hestia (GoTrue + PostgREST) |
| `BACKEND_ANON_KEY` | Chiave pubblica `anon` dell'istanza Hestia |
| `GOOGLE_SERVER_CLIENT_ID` | ID opzionale del client OAuth *Web* (se non ricavato da `google-services.json`) |

### Comandi locali

Serve **Flutter 3.47.4 / Dart 3.13.3**, SDK Android (`compileSdk = 36`, `targetSdk = 36`, `minSdk = 26`) e Java 17:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

<details>
<summary>Workflow CI e secret GitHub</summary>

In `.github/workflows/` sono presenti tre workflow:

| Workflow | Ruolo |
| :--- | :--- |
| `ci.yml` | Analisi (`flutter analyze`), controllo che i `*.g.dart` di Drift siano allineati, test (`flutter test`) e build APK manuale (`workflow_dispatch`). |
| `build.yml` | Compila in parallelo gli APK per architettura (`arm64-v8a`, `armeabi-v7a`, `x86_64`) e l'APK universale tramite `GabryXnLab/flutter-ci`. |
| `release.yml` | Esegue `ci.yml`, richiama `build.yml`, verifica che gli APK non siano firmati con chiave debug, genera `amphion-<versione>.sha256` e pubblica la release su GitHub. |

Secret opzionali supportati dai workflow:
- `GOOGLE_SERVICES_JSON`: contenuto di `android/app/google-services.json`.
- `ANDROID_KEYSTORE`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`: keystore di release in base64 e relative credenziali (obbligatori per `release.yml`).
- `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`: notifiche opzionali di build.

</details>

## Architettura

- **Flutter 3.47.4 / Dart 3.13.3** con stato gestito da **Riverpod 3** (`flutter_riverpod`).
- **Drift / SQLite** con `DriftNativeOptions(shareAcrossIsolates: true)`, modalità `WAL`, `busy_timeout = 5000`, `foreign_keys = ON` e date ISO-8601 UTC (`store_date_time_values_as_text: true` in `build.yaml`).
- **Design**: Material 3 (scuro/chiaro, `dynamic_color`), font **`Figtree`**, sole icone **`lucide_icons_flutter`**, grafici con `fl_chart`.
- **Android nativo**: Gradle `9.3.1`, AGP `9.1.0`, Kotlin `2.4.0`, `WorkManager 2.10.2`, `permission_handler ^12.0.0`.

<details>
<summary>Struttura del repository (<code>lib/</code> e <code>android/</code>)</summary>

```text
lib/
  main.dart                     punto d'ingresso dell'app
  src/
    core/                       modelli, filtri, hash MD5, lock esclusivo, path NFC, ReadState
    data/
      config_backup.dart        esportazione/importazione portabile JSON delle coppie
      device_fs.dart            scansione locale a 3 stati, cestino .amphion-trash/
      hestia_client.dart        client HTTP puro dart:io per GoTrue e PostgREST
      db/database.dart          schema Drift (DriveAccounts, SyncPairs, SyncEntries, SyncConflicts, …)
    drive/
      drive_auth.dart           OAuth2 via google_sign_in v7 (token in memoria)
      drive_client.dart         client Drive v3 puro dart:io (BFS, multipart, resumable 308)
      drive_models.dart         modelli e eccezioni Drive
      drive_remote.dart         scansione remota e adattatore per il motore
      cloud_routines.dart       identità dispositivo (UUID v4) e backup routine su Hestia
    sync/
      planner.dart              pianificatore puro a 3 vie, rename, conflitti, kill switch
      engine.dart               esecutore del piano, dry-run, ri-verifica, progresso
      background.dart           bridge headless verso WorkManager
      providers.dart            provider Riverpod
    ui/
      app_shell.dart            shell a 4 schede e banner di sincronizzazione attiva
      theme.dart                token AmphionTokens e tipografia AmphionType
      screens/                  Home, Coppie, Editor coppia, Attività, Impostazioni
      widgets/                  kit componenti, schede coppia, grafici, picker Drive

android/
  app/src/main/
    AndroidManifest.xml         permessi, MANAGE_EXTERNAL_STORAGE, SystemForegroundService dataSync
    kotlin/dev/local/amphion/
      MainActivity.kt           canali nativi Flutter
      NetworkWatcher.kt         stato rete (Wi-Fi / dati mobili / offline)
      SyncScheduler.kt          pianificazione periodica WorkManager
      SyncWorker.kt             worker globale con ForegroundInfo(dataSync) e onTimeout
```

</details>

## Licenza e crediti

- **Carattere**: [Figtree](https://github.com/erikdkennedy/figtree), licenza [SIL OFL 1.1](fonts/OFL.txt).
- **Icone**: [Lucide](https://lucide.dev), licenza ISC (`lucide_icons_flutter`).
- **Kagami**: ispirazione per il design system, il kit di componenti e i pattern di integrazione Drive/WorkManager.
- **Hestia**: backend self-hosted (GoTrue + PostgREST) per autenticazione e backup delle routine per dispositivo.
