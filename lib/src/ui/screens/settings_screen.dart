/// Schermata Impostazioni: account Google, permessi Android, aspetto e backup.
library;

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/models.dart';
import '../../data/config_backup.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/kit.dart';

/// Impostazioni globali di Ponte.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  PermissionStatus _storageStatus = PermissionStatus.denied;
  PermissionStatus _notifStatus = PermissionStatus.denied;
  bool _authBusy = false;
  bool _backupBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    try {
      final storage = await Permission.manageExternalStorage.status;
      final notif = await Permission.notification.status;
      if (!mounted) return;
      setState(() {
        _storageStatus = storage;
        _notifStatus = notif;
      });
    } on Object {
      // Su piattaforme non Android (es. test Linux) i permessi non esistono.
    }
  }

  Future<void> _requestPermission(Permission permission) async {
    final status = await permission.request();
    if (!mounted) return;
    if (status.isPermanentlyDenied ||
        (permission == Permission.manageExternalStorage && !status.isGranted)) {
      await openAppSettings();
    }
    await _refreshPermissions();
  }

  Future<void> _connectGoogleAccount({String? reconnectEmail}) async {
    setState(() => _authBusy = true);
    try {
      final driveAuth = ref.read(driveAuthProvider);
      final db = ref.read(databaseProvider);

      if (reconnectEmail != null) {
        await driveAuth.tokenForAccount(
          reconnectEmail,
          forceRefresh: true,
          promptIfUnauthorized: true,
        );
        final existing = await db.getAccountByEmail(reconnectEmail);
        if (existing != null) {
          await db.setAccountNeedsReauth(existing.id, false);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Account $reconnectEmail ricollegato.')),
          );
        }
      } else {
        final signedIn = await driveAuth.signInInteractive();
        final existing = await db.getAccountByEmail(signedIn.email);
        await db.upsertAccount(
          DriveAccountInfo(
            id: existing?.id ?? signedIn.id,
            email: signedIn.email,
            displayName: signedIn.displayName,
            photoUrl: signedIn.photoUrl,
            needsReauth: false,
            createdAt: existing?.createdAt ?? DateTime.now().toUtc(),
          ),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Collegato ${signedIn.email}.')),
          );
        }
      }
    } on Object catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Autenticazione non riuscita: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  Future<void> _disconnectAccount(DriveAccountInfo account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Disconnetti account'),
        content: Text(
          'Vuoi scollegare ${account.email}? Verranno rimosse anche le coppie associate su questo dispositivo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.tokens.danger,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Disconnetti'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await ref.read(driveAuthProvider).signOut(account.email);
    await ref.read(databaseProvider).deleteAccount(account.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${account.email} disconnesso.')),
      );
    }
  }

  Future<void> _exportConfig() async {
    setState(() => _backupBusy = true);
    try {
      final pairs = await ref.read(databaseProvider).getPairs();
      final jsonText = exportPairsToJson(pairs);
      final bytes = utf8.encode(jsonText);
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Esporta configurazione Ponte',
        fileName: 'ponte-config.json',
        bytes: bytes,
      );
      if (!mounted) return;
      if (savedUri != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Esportate ${pairs.length} coppie in JSON.'),
          ),
        );
      }
    } on Object catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Esportazione non riuscita: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importConfig() async {
    setState(() => _backupBusy = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked.isEmpty) return;
      final file = picked.first;
      String raw;
      if (file.path != null) {
        raw = await File(file.path!).readAsString();
      } else {
        final fileBytes = await file.readAsBytes();
        raw = utf8.decode(fileBytes);
      }

      final db = ref.read(databaseProvider);
      final accounts = await db.getAccounts();
      final map = {
        for (final acc in accounts) acc.email: acc.id,
      };
      final result = importPairsFromJson(raw, emailToAccountId: map);
      for (final pair in result.pairs) {
        await db.upsertPair(pair);
      }

      if (!mounted) return;
      final msg = StringBuffer(
        'Importate ${result.pairs.length} coppie.',
      );
      if (result.missingEmails.isNotEmpty) {
        msg.write(
          ' Account mancanti: ${result.missingEmails.join(", ")}.',
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg.toString())),
      );
    } on Object catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Importazione non riuscita: $err')),
        );
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts =
        ref.watch(accountsProvider).value ?? const <DriveAccountInfo>[];
    final themeMode = ref.watch(themeModeProvider);
    final tokens = context.tokens;

    final themeIndex = switch (themeMode) {
      ThemeMode.system => 0,
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impostazioni'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          KSection(
            'Account Google',
            trailing: TextButton.icon(
              onPressed: _authBusy ? null : () => _connectGoogleAccount(),
              icon: const Icon(LucideIcons.plus, size: 15),
              label: const Text('Aggiungi'),
            ),
          ),
          if (accounts.isEmpty)
            KCard(
              child: KEmpty(
                compact: true,
                icon: LucideIcons.userPlus,
                title: 'Nessun account collegato',
                message: 'Collega un account Google per sincronizzare Drive.',
                action: KButton(
                  label: 'Collega Google',
                  icon: LucideIcons.logIn,
                  busy: _authBusy,
                  onPressed: _authBusy ? null : () => _connectGoogleAccount(),
                ),
              ),
            )
          else
            KGroup(
              children: [
                for (final account in accounts)
                  KTile(
                    icon: account.needsReauth
                        ? LucideIcons.shieldAlert
                        : LucideIcons.userCheck,
                    tint: account.needsReauth ? tokens.warning : tokens.success,
                    title: account.displayName?.isNotEmpty == true
                        ? account.displayName!
                        : account.email,
                    subtitle: account.needsReauth
                        ? '${account.email} · Accesso richiesto'
                        : account.email,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (account.needsReauth)
                          IconButton(
                            tooltip: 'Ricollega account',
                            onPressed: _authBusy
                                ? null
                                : () => _connectGoogleAccount(
                                      reconnectEmail: account.email,
                                    ),
                            icon: Icon(
                              LucideIcons.refreshCw,
                              size: 18,
                              color: tokens.warning,
                            ),
                          ),
                        IconButton(
                          tooltip: 'Disconnetti',
                          onPressed: () => _disconnectAccount(account),
                          icon: Icon(
                            LucideIcons.logOut,
                            size: 18,
                            color: tokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 22),
          const KSection('Permessi Android'),
          KGroup(
            children: [
              KTile(
                icon: LucideIcons.hardDrive,
                tint: _storageStatus.isGranted ? tokens.success : tokens.warning,
                title: 'Accesso completo ai file',
                subtitle: _storageStatus.isGranted
                    ? 'Concesso (MANAGE_EXTERNAL_STORAGE)'
                    : 'Richiesto per sincronizzare cartelle fuori dall\'app',
                trailing: _storageStatus.isGranted
                    ? Icon(LucideIcons.check, size: 18, color: tokens.success)
                    : TextButton(
                        onPressed: () => _requestPermission(
                          Permission.manageExternalStorage,
                        ),
                        child: const Text('Abilita'),
                      ),
              ),
              KTile(
                icon: LucideIcons.bell,
                tint: _notifStatus.isGranted ? tokens.success : tokens.muted,
                title: 'Notifiche',
                subtitle: _notifStatus.isGranted
                    ? 'Concesse per avanzamento ed errori'
                    : 'Consigliate per avvisi su conflitti e riautenticazione',
                trailing: _notifStatus.isGranted
                    ? Icon(LucideIcons.check, size: 18, color: tokens.success)
                    : TextButton(
                        onPressed: () =>
                            _requestPermission(Permission.notification),
                        child: const Text('Abilita'),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const KSection('Aspetto'),
          KCard(
            padding: const EdgeInsets.all(14),
            child: KSegmented(
              options: const ['Sistema', 'Chiaro', 'Scuro'],
              icons: const [
                LucideIcons.monitor,
                LucideIcons.sun,
                LucideIcons.moon,
              ],
              index: themeIndex,
              onChanged: (idx) {
                final mode = switch (idx) {
                  1 => ThemeMode.light,
                  2 => ThemeMode.dark,
                  _ => ThemeMode.system,
                };
                ref.read(themeModeProvider.notifier).setMode(mode);
              },
            ),
          ),
          const SizedBox(height: 22),
          const KSection('Backup configurazione'),
          KGroup(
            children: [
              KTile(
                icon: LucideIcons.download,
                title: 'Esporta JSON',
                subtitle:
                    'Salva le coppie configurate (senza token OAuth o segreti).',
                onTap: _backupBusy ? null : _exportConfig,
                trailing: Icon(
                  LucideIcons.chevronRight,
                  size: 17,
                  color: tokens.muted,
                ),
              ),
              KTile(
                icon: LucideIcons.upload,
                title: 'Importa JSON',
                subtitle:
                    'Ripristina le coppie rimappandole sugli account collegati.',
                onTap: _backupBusy ? null : _importConfig,
                trailing: Icon(
                  LucideIcons.chevronRight,
                  size: 17,
                  color: tokens.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const KSection('Note importanti'),
          KCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.info, size: 17, color: tokens.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'OAuth in modalità Testing (7 giorni)',
                        style: PonteType.title(14, weight: 700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Se il progetto Google Cloud non è pubblicato in produzione, le autorizzazioni OAuth possono scadere ogni 7 giorni. In quel caso Ponte segnala l\'account e basta toccare "Ricollega".',
                  style: PonteType.body(12.5, color: tokens.muted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(
                      LucideIcons.shield,
                      size: 17,
                      color: tokens.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Distribuzione sideload e storage',
                        style: PonteType.title(14, weight: 700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Ponte è pensato per installazione diretta (sideload) perché utilizza MANAGE_EXTERNAL_STORAGE per sincronizzare cartelle arbitrarie del dispositivo senza passare dal framework SAF.',
                  style: PonteType.body(12.5, color: tokens.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
