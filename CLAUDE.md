# CLAUDE.md — Amphion

App Flutter/Dart di sincronizzazione bidirezionale dispositivo ↔ Google Drive, con design system ripreso da `kagami` e CI basata sui template di `build-kit`.

## Vincoli

- **Flutter 3.47.4 / Dart 3.13.3**, Gradle `9.3.1`, AGP `9.1.0`, Kotlin `2.4.0`, `compileSdk = 36`, `targetSdk = 36`.
- **`permission_handler` bloccato a `^12.0.0`** (compatibilità AGP 9.1.0 / Flutter 3.47).
- **`android/gradle.properties`**: mantenere `android.newDsl=false` e `android.builtInKotlin=false`.
- **`build.yaml`**: mantenere `store_date_time_values_as_text: true` per Drift (date ISO-8601 UTC).
- **Drift**: usare `DriftNativeOptions(shareAcrossIsolates: true)` con `WAL`, `busy_timeout = 5000`, `foreign_keys = ON`.
- **WorkManager Android**: `androidx.work:work-runtime:2.10.2` (gestisce `onTimeout` per quota `dataSync` 6h/24h su Android 15/16) e `SystemForegroundService` con `foregroundServiceType="dataSync"`.
- **Design**: font `Figtree`, sole icone `lucide_icons_flutter` (mai `Icons.*` misti), token `AmphionTokens` / `AmphionType` in `lib/src/ui/theme.dart`.
- **Sicurezza sync**: tre stati sulla radice (`present`/`absent`/`unknown`); `.amphion-*` sempre escluso; kill switch sulle cancellazioni massive; mai `files.delete` permanente quando basta `trashed = true`.
- **Auth**: `google_sign_in` v7 via `GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes` (Play Services non espone refresh token).
- **Convenzioni**: identificatori in inglese; UI, commenti, docs e commit in italiano. Nessun segreto (`google-services.json`, `key.properties`) in git.

## Comandi

```bash
export PATH="$HOME/sdk/flutter/bin:$PATH"
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
```
