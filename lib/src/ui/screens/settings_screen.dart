/// Schermata Impostazioni: account Google, permessi Android, aspetto e backup.
library;

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/models.dart';
import '../../data/config_backup.dart';
import '../../data/hestia_client.dart';
import '../../drive/cloud_routines.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/kit.dart';

/// Impostazioni globali di Amphion.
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
  bool _hestiaBusy = false;
  bool _cloudBusy = false;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _emailController.dispose();
    _passwordController.dispose();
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

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _hestiaSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _showSnack('Inserisci email e password.');
      return;
    }
    setState(() => _hestiaBusy = true);
    try {
      await ref.read(hestiaSessionProvider.notifier).signInWithPassword(
            email: email,
            password: password,
          );
      _passwordController.clear();
      _showSnack('Accesso effettuato come $email.');
    } on Object catch (err) {
      _showSnack('Accesso non riuscito: $err');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _hestiaSignUp() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.length < 8) {
      _showSnack('Inserisci email e una password di almeno 8 caratteri.');
      return;
    }
    setState(() => _hestiaBusy = true);
    try {
      final outcome = await ref.read(hestiaSessionProvider.notifier).signUp(
            email: email,
            password: password,
          );
      _passwordController.clear();
      if (outcome.needsEmailConfirmation) {
        _showSnack(
          'Account creato. Controlla l\'email per confermare l\'indirizzo.',
        );
      } else {
        _showSnack('Account creato e accesso effettuato.');
      }
    } on Object catch (err) {
      _showSnack('Registrazione non riuscita: $err');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _hestiaRecoverPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnack('Inserisci prima la tua email per il recupero password.');
      return;
    }
    setState(() => _hestiaBusy = true);
    try {
      await ref.read(hestiaSessionProvider.notifier).recoverPassword(email);
      _showSnack('Email di recupero inviata a $email (se registrata).');
    } on Object catch (err) {
      _showSnack('Recupero non riuscito: $err');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _hestiaSignInWithGoogle() async {
    setState(() => _hestiaBusy = true);
    try {
      await ref.read(driveAuthProvider).ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        _showSnack('Token ID Google non disponibile su questa build.');
        return;
      }
      await ref
          .read(hestiaSessionProvider.notifier)
          .signInWithGoogleIdToken(idToken);
      _showSnack('Accesso effettuato con Google (${account.email}).');
    } on Object catch (err) {
      _showSnack('Accesso Google non riuscito: $err');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _hestiaChangePassword() async {
    final controller = TextEditingController();
    final newPassword = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cambia password'),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Nuova password (min. 8 caratteri)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newPassword == null || newPassword.length < 8) return;

    setState(() => _hestiaBusy = true);
    try {
      await ref
          .read(hestiaSessionProvider.notifier)
          .updatePassword(newPassword);
      _showSnack('Password aggiornata.');
    } on Object catch (err) {
      _showSnack('Cambio password non riuscito: $err');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _hestiaSignOut() async {
    setState(() => _hestiaBusy = true);
    try {
      await ref.read(hestiaSessionProvider.notifier).signOut();
      _showSnack('Disconnesso dall\'account Amphion.');
    } finally {
      if (mounted) setState(() => _hestiaBusy = false);
    }
  }

  Future<void> _editDeviceName(DeviceIdentity current) async {
    final controller = TextEditingController(text: current.deviceName);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nome dispositivo'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nome visibile nei backup cloud',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated == null || updated.isEmpty) return;
    await ref.read(deviceIdentityProvider.notifier).setName(updated);
  }

  Future<void> _saveRoutinesToCloud() async {
    setState(() => _cloudBusy = true);
    try {
      final saved =
          await ref.read(cloudRoutinesControllerProvider).saveCurrentDevice();
      _showSnack(
        'Salvate ${saved.pairCount} coppie su Hestia per "${saved.deviceName}".',
      );
    } on HestiaException catch (err) {
      _showSnack(err.toString());
    } on Object catch (err) {
      _showSnack('Salvataggio cloud non riuscito: $err');
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }
  }

  Future<void> _openCloudRestoreSheet() async {
    setState(() => _cloudBusy = true);
    List<DeviceRoutineBackup> devices;
    try {
      devices = await ref.read(cloudRoutinesControllerProvider).listDevices();
    } on HestiaException catch (err) {
      _showSnack(err.toString());
      if (mounted) setState(() => _cloudBusy = false);
      return;
    } on Object catch (err) {
      _showSnack('Recupero elenco dispositivi non riuscito: $err');
      if (mounted) setState(() => _cloudBusy = false);
      return;
    } finally {
      if (mounted) setState(() => _cloudBusy = false);
    }

    if (!mounted) return;
    await showAmphionSheet<void>(
      context,
      title: 'Dispositivi salvati',
      scrollable: true,
      builder: (sheetContext) {
        if (devices.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: KEmpty(
              compact: true,
              icon: LucideIcons.cloudOff,
              title: 'Nessun backup cloud',
              message:
                  'Salva le routine da un dispositivo per ritrovarle qui.',
            ),
          );
        }
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final tokens = context.tokens;
            return ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              itemCount: devices.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final backup = devices[index];
                final date = DateFormat('dd/MM/yyyy HH:mm')
                    .format(backup.updatedAt.toLocal());
                return KCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.smartphone,
                            size: 18,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              backup.deviceName,
                              style: AmphionType.title(14.5, weight: 700),
                            ),
                          ),
                          Text(
                            '${backup.pairCount} coppie',
                            style: AmphionType.label(
                              size: 12,
                              color: tokens.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Aggiornato: $date',
                        style: AmphionType.body(12, color: tokens.muted),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: KButton(
                              label: 'Ripristina',
                              icon: LucideIcons.download,
                              height: 42,
                              onPressed: () async {
                                try {
                                  final result = await ref
                                      .read(cloudRoutinesControllerProvider)
                                      .restoreBackup(backup);
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                  }
                                  final msg = StringBuffer(
                                    'Ripristinate ${result.pairs.length} coppie da "${backup.deviceName}".',
                                  );
                                  if (result.missingEmails.isNotEmpty) {
                                    msg.write(
                                      ' Collega prima Google Drive per: ${result.missingEmails.join(", ")}.',
                                    );
                                  }
                                  _showSnack(msg.toString());
                                } on Object catch (err) {
                                  _showSnack('Ripristino non riuscito: $err');
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          KIconAction(
                            icon: LucideIcons.trash2,
                            size: 42,
                            tooltip: 'Elimina backup',
                            onPressed: () async {
                              try {
                                await ref
                                    .read(cloudRoutinesControllerProvider)
                                    .deleteDevice(backup.deviceId);
                                setSheetState(() {
                                  devices = devices
                                      .where(
                                        (d) => d.deviceId != backup.deviceId,
                                      )
                                      .toList();
                                });
                              } on Object catch (err) {
                                _showSnack('Eliminazione non riuscita: $err');
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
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
        dialogTitle: 'Esporta configurazione Amphion',
        fileName: 'amphion-config.json',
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
    final hestiaConfig = ref.watch(hestiaConfigProvider);
    final hestiaSession = ref.watch(hestiaSessionProvider);
    final deviceIdentity = ref.watch(deviceIdentityProvider);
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
          const KSection('Account Amphion (Hestia)'),
          if (!hestiaConfig.isConfigured)
            KCard(
              color: tokens.warning.withValues(alpha: 0.12),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.serverOff, size: 18, color: tokens.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hestia non è configurato in questa build. Compila con '
                      '--dart-define=BACKEND_URL=... e --dart-define=BACKEND_ANON_KEY=... '
                      'per abilitare login e salvataggio cloud delle routine.',
                      style: AmphionType.body(12.5, color: tokens.muted),
                    ),
                  ),
                ],
              ),
            )
          else if (hestiaSession != null)
            KGroup(
              children: [
                KTile(
                  icon: LucideIcons.userCheck,
                  tint: tokens.success,
                  title: hestiaSession.user.email,
                  subtitle: 'Sessione attiva su Hestia',
                  trailing: TextButton(
                    onPressed: _hestiaBusy ? null : _hestiaSignOut,
                    child: const Text('Esci'),
                  ),
                ),
                KTile(
                  icon: LucideIcons.keyRound,
                  title: 'Cambia password',
                  subtitle: 'Aggiorna la password dell\'account Amphion.',
                  onTap: _hestiaBusy ? null : _hestiaChangePassword,
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    size: 17,
                    color: tokens.muted,
                  ),
                ),
              ],
            )
          else
            KCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(LucideIcons.mail, size: 18),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(LucideIcons.lock, size: 18),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _hestiaBusy ? null : _hestiaRecoverPassword,
                      child: const Text('Password dimenticata?'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  KButton(
                    label: 'Accedi',
                    icon: LucideIcons.logIn,
                    expand: true,
                    busy: _hestiaBusy,
                    onPressed: _hestiaBusy ? null : _hestiaSignIn,
                  ),
                  const SizedBox(height: 8),
                  KGhostButton(
                    label: 'Crea account',
                    icon: LucideIcons.userPlus,
                    expand: true,
                    onPressed: _hestiaBusy ? null : _hestiaSignUp,
                  ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: tokens.line),
                  const SizedBox(height: 12),
                  KGhostButton(
                    label: 'Continua con Google',
                    icon: LucideIcons.globe,
                    expand: true,
                    onPressed: _hestiaBusy ? null : _hestiaSignInWithGoogle,
                  ),
                ],
              ),
            ),
          const SizedBox(height: 22),
          const KSection('Routine sul cloud (per dispositivo)'),
          KGroup(
            children: [
              KTile(
                icon: LucideIcons.smartphone,
                title: deviceIdentity.deviceName,
                subtitle: 'ID dispositivo: ${deviceIdentity.shortId}',
                onTap: () => _editDeviceName(deviceIdentity),
                trailing: Icon(
                  LucideIcons.pencil,
                  size: 16,
                  color: tokens.muted,
                ),
              ),
              Opacity(
                opacity: hestiaConfig.isConfigured ? 1 : 0.5,
                child: KTile(
                  icon: LucideIcons.cloudUpload,
                  tint: hestiaConfig.isConfigured
                      ? context.colors.primary
                      : tokens.muted,
                  title: 'Salva routine su Hestia',
                  subtitle: hestiaConfig.isConfigured
                      ? 'Carica le coppie locali associate a questo dispositivo (senza segreti).'
                      : 'Richiede Hestia configurato in questa build.',
                  onTap: _cloudBusy || !hestiaConfig.isConfigured
                      ? null
                      : _saveRoutinesToCloud,
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    size: 17,
                    color: tokens.muted,
                  ),
                ),
              ),
              Opacity(
                opacity: hestiaConfig.isConfigured ? 1 : 0.5,
                child: KTile(
                  icon: LucideIcons.cloudDownload,
                  title: 'Recupera da un dispositivo',
                  subtitle: hestiaConfig.isConfigured
                      ? 'Scegli un dispositivo salvato sul tuo account Hestia.'
                      : 'Richiede Hestia configurato in questa build.',
                  onTap: _cloudBusy || !hestiaConfig.isConfigured
                      ? null
                      : _openCloudRestoreSheet,
                  trailing: Icon(
                    LucideIcons.chevronRight,
                    size: 17,
                    color: tokens.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          KSection(
            'Google Drive',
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
                icon: LucideIcons.hardDrive,
                title: 'Nessun Google Drive collegato',
                message:
                    'Collega uno o più account Google per sfogliare e sincronizzare le cartelle Drive.',
                action: KButton(
                  label: 'Collega Google Drive',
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
                        style: AmphionType.title(14, weight: 700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Se il progetto Google Cloud non è pubblicato in produzione, le autorizzazioni OAuth possono scadere ogni 7 giorni. In quel caso Amphion segnala l\'account e basta toccare "Ricollega".',
                  style: AmphionType.body(12.5, color: tokens.muted),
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
                        style: AmphionType.title(14, weight: 700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Amphion è pensato per installazione diretta (sideload) perché utilizza MANAGE_EXTERNAL_STORAGE per sincronizzare cartelle arbitrarie del dispositivo senza passare dal framework SAF.',
                  style: AmphionType.body(12.5, color: tokens.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
