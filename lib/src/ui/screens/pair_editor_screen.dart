/// Schermata completa di creazione e modifica di una coppia di sincronizzazione.
library;

import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models.dart';
import '../../core/path_utils.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/drive_picker_sheet.dart';
import '../widgets/kit.dart';

/// Editor per creare o modificare una [SyncPairConfig].
class PairEditorScreen extends ConsumerStatefulWidget {
  const PairEditorScreen({
    this.initialPair,
    super.key,
  });

  final SyncPairConfig? initialPair;

  @override
  ConsumerState<PairEditorScreen> createState() => _PairEditorScreenState();
}

class _PairEditorScreenState extends ConsumerState<PairEditorScreen> {
  final _nameController = TextEditingController();
  final _includeExtController = TextEditingController();
  final _excludeExtController = TextEditingController();
  final _includePatController = TextEditingController();
  final _excludePatController = TextEditingController();
  final _minMbController = TextEditingController();
  final _maxMbController = TextEditingController();
  final _intervalController = TextEditingController();
  final _retentionController = TextEditingController();
  final _maxDeleteCountController = TextEditingController();
  final _maxDeletePctController = TextEditingController();

  String? _accountId;
  String _accountEmail = '';
  String _localPath = '';
  String _driveFolderId = '';
  String _driveFolderName = '';
  SyncMode _mode = SyncMode.twoWay;
  ConflictStrategy _conflictStrategy = ConflictStrategy.keepBoth;
  bool _enabled = true;

  // Filtri
  bool _skipHidden = true;
  bool _respectNomedia = true;
  bool _skipGoogleDocs = true;

  // Vincoli
  bool _wifiOnly = true;
  bool _chargingOnly = false;
  int _minBatteryPercent = 20;
  bool _useLocalTrash = true;

  // Primo avvio
  bool _assumeIdentical = false;

  bool _saving = false;
  String? _validationError;

  bool get _isEditing => widget.initialPair != null;

  @override
  void initState() {
    super.initState();
    final pair = widget.initialPair;
    if (pair != null) {
      _nameController.text = pair.name;
      _accountId = pair.accountId;
      _accountEmail = pair.accountEmail;
      _localPath = pair.localPath;
      _driveFolderId = pair.driveFolderId;
      _driveFolderName = pair.driveFolderName;
      _mode = pair.mode;
      _conflictStrategy = pair.conflictStrategy;
      _enabled = pair.enabled;

      final f = pair.filter;
      _skipHidden = f.skipHidden;
      _respectNomedia = f.respectNomedia;
      _skipGoogleDocs = f.skipGoogleDocs;
      _includeExtController.text = f.includeExtensions.join(', ');
      _excludeExtController.text = f.excludeExtensions.join(', ');
      _includePatController.text = f.includePatterns.join(', ');
      _excludePatController.text = f.excludePatterns.join(', ');
      if (f.minSizeBytes != null) {
        _minMbController.text =
            (f.minSizeBytes! / (1024 * 1024)).toStringAsFixed(1);
      }
      if (f.maxSizeBytes != null) {
        _maxMbController.text =
            (f.maxSizeBytes! / (1024 * 1024)).toStringAsFixed(1);
      }

      final c = pair.constraints;
      _wifiOnly = c.wifiOnly;
      _chargingOnly = c.chargingOnly;
      _minBatteryPercent = c.minBatteryPercent;
      _useLocalTrash = c.useLocalTrash;
      _intervalController.text = '${c.intervalMinutes}';
      _retentionController.text = '${c.trashRetentionDays}';
      _maxDeleteCountController.text = '${c.maxDeleteCount}';
      _maxDeletePctController.text = '${(c.maxDeletePercent * 100).round()}';
    } else {
      _intervalController.text = '60';
      _retentionController.text = '30';
      _maxDeleteCountController.text = '25';
      _maxDeletePctController.text = '50';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _includeExtController.dispose();
    _excludeExtController.dispose();
    _includePatController.dispose();
    _excludePatController.dispose();
    _minMbController.dispose();
    _maxMbController.dispose();
    _intervalController.dispose();
    _retentionController.dispose();
    _maxDeleteCountController.dispose();
    _maxDeletePctController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalFolder() async {
    // LocalFs usa percorsi filesystem dart:io (con MANAGE_EXTERNAL_STORAGE),
    // non URI content:// di pickDirectory().
    // ignore: deprecated_member_use
    final selected = await FilePicker.getDirectoryPath(
      dialogTitle: 'Scegli cartella locale',
    );
    if (selected == null || selected.isEmpty || !mounted) return;
    setState(() {
      _localPath = selected;
      _validationError = null;
      if (_nameController.text.trim().isEmpty) {
        final normalized = selected.replaceAll(r'\', '/');
        final parts = normalized.split('/').where((s) => s.isNotEmpty).toList();
        if (parts.isNotEmpty) {
          _nameController.text = parts.last;
        }
      }
    });
  }

  Future<void> _pickDriveFolder() async {
    if (_accountEmail.isEmpty) {
      setState(() {
        _validationError = 'Collega o seleziona prima un account Google.';
      });
      return;
    }
    final result = await showDrivePickerSheet(
      context,
      driveAuth: ref.read(driveAuthProvider),
      accountEmail: _accountEmail,
      initialFolderId: _driveFolderId.isEmpty ? 'root' : _driveFolderId,
      initialFolderName:
          _driveFolderName.isEmpty ? 'Il mio Drive' : _driveFolderName,
    );
    if (result == null || !mounted) return;
    setState(() {
      _driveFolderId = result.id;
      _driveFolderName = result.name;
      _validationError = null;
    });
  }

  String? _validate(List<SyncPairConfig> existingPairs) {
    final name = _nameController.text.trim();
    if (name.isEmpty) return 'Inserisci un nome per la coppia.';
    if (_accountId == null || _accountId!.isEmpty) {
      return 'Seleziona un account Google.';
    }
    if (_localPath.trim().isEmpty) {
      return 'Seleziona una cartella sul dispositivo.';
    }
    if (_driveFolderId.trim().isEmpty) {
      return 'Seleziona una cartella su Google Drive.';
    }

    final currentId = widget.initialPair?.id;
    for (final other in existingPairs) {
      if (other.id == currentId) continue;
      if (pathsOverlap(_localPath, other.localPath)) {
        return 'La cartella locale si sovrappone con la coppia "${other.name}" (${other.localPath}).';
      }
    }
    return null;
  }

  Future<void> _save() async {
    final existingPairs =
        ref.read(pairsProvider).value ?? const <SyncPairConfig>[];
    final error = _validate(existingPairs);
    if (error != null) {
      setState(() => _validationError = error);
      return;
    }

    setState(() {
      _saving = true;
      _validationError = null;
    });

    final now = DateTime.now().toUtc();
    final filter = SyncFilter(
      includeExtensions: _splitCsv(_includeExtController.text),
      excludeExtensions: _splitCsv(_excludeExtController.text),
      includePatterns: _splitCsv(_includePatController.text),
      excludePatterns: _splitCsv(_excludePatController.text),
      minSizeBytes: _parseMbToBytes(_minMbController.text),
      maxSizeBytes: _parseMbToBytes(_maxMbController.text),
      skipHidden: _skipHidden,
      respectNomedia: _respectNomedia,
      skipGoogleDocs: _skipGoogleDocs,
    );
    final constraints = SyncConstraints(
      wifiOnly: _wifiOnly,
      chargingOnly: _chargingOnly,
      minBatteryPercent: _minBatteryPercent,
      intervalMinutes:
          (int.tryParse(_intervalController.text.trim()) ?? 60).clamp(15, 1440),
      useLocalTrash: _useLocalTrash,
      trashRetentionDays:
          (int.tryParse(_retentionController.text.trim()) ?? 30).clamp(1, 365),
      maxDeleteCount:
          (int.tryParse(_maxDeleteCountController.text.trim()) ?? 25)
              .clamp(1, 10000),
      maxDeletePercent:
          ((double.tryParse(_maxDeletePctController.text.trim()) ?? 50) / 100)
              .clamp(0.05, 1.0),
    );

    final id = widget.initialPair?.id ?? _generateId();
    final pair = SyncPairConfig(
      id: id,
      accountId: _accountId!,
      accountEmail: _accountEmail,
      name: _nameController.text.trim(),
      localPath: _localPath.trim(),
      driveFolderId: _driveFolderId.trim(),
      driveFolderName: _driveFolderName.trim().isEmpty
          ? _driveFolderId.trim()
          : _driveFolderName.trim(),
      mode: _mode,
      conflictStrategy: _conflictStrategy,
      filter: filter,
      constraints: constraints,
      enabled: _enabled,
      startPageToken: widget.initialPair?.startPageToken,
      lastSyncAt: widget.initialPair?.lastSyncAt,
      lastStatus: widget.initialPair?.lastStatus,
      lastError: widget.initialPair?.lastError,
      createdAt: widget.initialPair?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      await ref.read(databaseProvider).upsertPair(pair);
      if (!_isEditing && _assumeIdentical && mounted) {
        await ref
            .read(activeSyncProvider.notifier)
            .syncPair(pair, baselineOnly: true);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on Object catch (err) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _validationError = 'Errore durante il salvataggio: $err';
      });
    }
  }

  Future<void> _deletePair() async {
    final pair = widget.initialPair;
    if (pair == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Elimina coppia'),
        content: Text(
          'Vuoi rimuovere "${pair.name}"? I file su dispositivo e su Google Drive non verranno toccati.',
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
            child: const Text('Elimina'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(databaseProvider).deletePair(pair.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accounts =
        ref.watch(accountsProvider).value ?? const <DriveAccountInfo>[];
    final tokens = context.tokens;

    // Se esiste un solo account e non è ancora selezionato, lo preselezioniamo.
    if (_accountId == null && accounts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _accountId != null) return;
        setState(() {
          _accountId = accounts.first.id;
          _accountEmail = accounts.first.email;
        });
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Modifica coppia' : 'Nuova coppia'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Elimina coppia',
              onPressed: _saving ? null : _deletePair,
              icon: Icon(LucideIcons.trash2, size: 19, color: tokens.danger),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
        children: [
          if (_validationError != null) ...[
            KCard(
              color: tokens.danger.withValues(alpha: 0.14),
              radius: 16,
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    LucideIcons.triangleAlert,
                    size: 18,
                    color: tokens.danger,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _validationError!,
                      style: AmphionType.body(12.5, color: tokens.danger),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const KSection('Generale'),
          KCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nome coppia',
                    hintText: 'Es. Foto, Documenti, Obsidian…',
                  ),
                ),
                const SizedBox(height: 14),
                if (accounts.isEmpty)
                  Text(
                    'Nessun account Google collegato. Aggiungilo da Impostazioni.',
                    style: AmphionType.body(12.5, color: tokens.warning),
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: accounts.any((a) => a.id == _accountId)
                        ? _accountId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Account Google',
                    ),
                    items: [
                      for (final acc in accounts)
                        DropdownMenuItem(
                          value: acc.id,
                          child: Text(
                            acc.email,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      final chosen = accounts.firstWhere((a) => a.id == value);
                      setState(() {
                        _accountId = chosen.id;
                        _accountEmail = chosen.email;
                        _validationError = null;
                      });
                    },
                  ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Coppia attiva', style: AmphionType.title(14.5)),
                  subtitle: Text(
                    'Includi nelle sincronizzazioni automatiche e manuali globali.',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                  value: _enabled,
                  onChanged: (value) => setState(() => _enabled = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const KSection('Cartelle'),
          KGroup(
            children: [
              KTile(
                icon: LucideIcons.smartphone,
                title: 'Cartella locale',
                subtitle: _localPath.isEmpty
                    ? 'Tocca per scegliere una cartella sul dispositivo'
                    : _localPath,
                trailing: Icon(
                  LucideIcons.folderSearch,
                  size: 18,
                  color: tokens.muted,
                ),
                onTap: _pickLocalFolder,
              ),
              KTile(
                icon: LucideIcons.cloud,
                title: 'Cartella Google Drive',
                subtitle: _driveFolderId.isEmpty
                    ? 'Tocca per scegliere o creare una cartella su Drive'
                    : (_driveFolderName.isEmpty
                        ? _driveFolderId
                        : _driveFolderName),
                trailing: Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: tokens.muted,
                ),
                onTap: _pickDriveFolder,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const KSection('Modalità di sincronizzazione'),
          KCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (final mode in SyncMode.values)
                  _RadioOptionRow(
                    selected: _mode == mode,
                    title: mode.label,
                    subtitle: mode.description,
                    onTap: () => setState(() => _mode = mode),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const KSection('Gestione conflitti'),
          KCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                for (final strategy in ConflictStrategy.values)
                  _RadioOptionRow(
                    selected: _conflictStrategy == strategy,
                    title: strategy.label,
                    subtitle: strategy.description,
                    onTap: () => setState(() => _conflictStrategy = strategy),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const KSection('Filtri file'),
          KCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Ignora file nascosti', style: AmphionType.title(14)),
                  subtitle: Text(
                    'Esclude file e cartelle che iniziano con "."',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                  value: _skipHidden,
                  onChanged: (v) => setState(() => _skipHidden = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Rispetta .nomedia', style: AmphionType.title(14)),
                  subtitle: Text(
                    'Salta le cartelle marcate con .nomedia.',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                  value: _respectNomedia,
                  onChanged: (v) => setState(() => _respectNomedia = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Escludi Google Docs', style: AmphionType.title(14)),
                  subtitle: Text(
                    'Ignora Docs, Sheets e Slides non binari.',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                  value: _skipGoogleDocs,
                  onChanged: (v) => setState(() => _skipGoogleDocs = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _includeExtController,
                  decoration: const InputDecoration(
                    labelText: 'Includi estensioni (separate da virgola)',
                    hintText: 'Es. jpg, pdf, md',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _excludeExtController,
                  decoration: const InputDecoration(
                    labelText: 'Escludi estensioni (separate da virgola)',
                    hintText: 'Es. tmp, bak, log',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _includePatController,
                  decoration: const InputDecoration(
                    labelText: 'Pattern inclusi (glob o re:...)',
                    hintText: 'Es. docs/**, *.pdf',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _excludePatController,
                  decoration: const InputDecoration(
                    labelText: 'Pattern esclusi (glob o re:...)',
                    hintText: 'Es. cache/**, *.part',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minMbController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Min (MB)',
                          hintText: 'Nessuno',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _maxMbController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Max (MB)',
                          hintText: 'Nessuno',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const KSection('Vincoli e sicurezza'),
          KCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Solo Wi-Fi', style: AmphionType.title(14)),
                  value: _wifiOnly,
                  onChanged: (v) => setState(() => _wifiOnly = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Solo in carica', style: AmphionType.title(14)),
                  value: _chargingOnly,
                  onChanged: (v) => setState(() => _chargingOnly = v),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text('Batteria minima', style: AmphionType.title(14)),
                    const Spacer(),
                    Text(
                      '$_minBatteryPercent%',
                      style: AmphionType.figure(14, color: tokens.muted),
                    ),
                  ],
                ),
                Slider(
                  value: _minBatteryPercent.toDouble(),
                  min: 0,
                  max: 80,
                  divisions: 8,
                  onChanged: (v) =>
                      setState(() => _minBatteryPercent = v.round()),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _intervalController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Intervallo automatico (minuti)',
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Cestino locale', style: AmphionType.title(14)),
                  subtitle: Text(
                    'Sposta i file eliminati in .amphion-trash invece di cancellarli subito.',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                  value: _useLocalTrash,
                  onChanged: (v) => setState(() => _useLocalTrash = v),
                ),
                if (_useLocalTrash) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: _retentionController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Conservazione cestino (giorni)',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Kill switch anti-eliminazione',
                  style: AmphionType.title(14, weight: 700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Blocca la sincronizzazione se le eliminazioni superano una di queste soglie.',
                  style: AmphionType.body(12, color: tokens.muted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _maxDeleteCountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max file',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _maxDeletePctController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max %',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!_isEditing) ...[
            const SizedBox(height: 18),
            const KSection('Primo avvio'),
            KCard(
              padding: const EdgeInsets.all(16),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Assume identical', style: AmphionType.title(14.5)),
                subtitle: Text(
                  'Se le due cartelle sono già identiche, registra solo lo stato base senza trasferire file al primo avvio.',
                  style: AmphionType.body(12, color: tokens.muted),
                ),
                value: _assumeIdentical,
                onChanged: (v) => setState(() => _assumeIdentical = v),
              ),
            ),
          ],
          const SizedBox(height: 22),
          KButton(
            label: _isEditing ? 'Salva modifiche' : 'Crea coppia',
            icon: LucideIcons.check,
            expand: true,
            busy: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }

  static List<String> _splitCsv(String raw) => raw
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  static int? _parseMbToBytes(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    final mb = double.tryParse(cleaned);
    if (mb == null || mb < 0) return null;
    return (mb * 1024 * 1024).round();
  }

  static String _generateId() {
    final rng = Random.secure();
    final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

class _RadioOptionRow extends StatelessWidget {
  const _RadioOptionRow({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final tokens = context.tokens;
    return KPress(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                selected ? LucideIcons.circleDot : LucideIcons.circle,
                size: 17,
                color: selected ? scheme.primary : tokens.muted,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AmphionType.title(
                      14,
                      weight: selected ? 700 : 600,
                      color: selected ? scheme.onSurface : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
