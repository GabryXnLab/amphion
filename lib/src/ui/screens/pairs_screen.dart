/// Schermata con elenco, ricerca e filtri delle coppie di sincronizzazione.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/pair_card.dart';
import 'pair_editor_screen.dart';

/// Gestione delle coppie configurate con anteprima (dry-run) e sync manuale.
class PairsScreen extends ConsumerStatefulWidget {
  const PairsScreen({super.key});

  @override
  ConsumerState<PairsScreen> createState() => _PairsScreenState();
}

class _PairsScreenState extends ConsumerState<PairsScreen> {
  final TextEditingController _searchController = TextEditingController();
  SyncMode? _selectedMode;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor([SyncPairConfig? pair]) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PairEditorScreen(initialPair: pair),
      ),
    );
  }

  Future<void> _toggleEnabled(SyncPairConfig pair, bool enabled) async {
    final db = ref.read(databaseProvider);
    await db.setPairEnabled(pair.id, enabled);
  }

  Future<void> _previewPair(SyncPairConfig pair) async {
    final notifier = ref.read(activeSyncProvider.notifier);
    final plan = await notifier.previewPair(pair);
    if (!mounted) return;
    if (plan == null) {
      final err = ref.read(activeSyncProvider).lastError;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Impossibile calcolare l\'anteprima.'),
        ),
      );
      return;
    }
    final confirmMassDelete = await _showDryRunSummarySheet(
      context,
      pair: pair,
      plan: plan,
    );
    if (confirmMassDelete == true && mounted) {
      await notifier.syncPair(
        pair,
        confirmMassDelete: true,
      );
    }
  }

  Future<void> _syncPair(SyncPairConfig pair) async {
    final summary = await ref.read(activeSyncProvider.notifier).syncPair(pair);
    if (!mounted || summary == null) return;

    if (summary.status == SyncRunStatus.abortedKillSwitch) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Eliminazione massiva bloccata'),
          content: Text(
            summary.errorSummary ??
                'Il kill switch ha fermato la sincronizzazione perché troppe eliminazioni erano previste.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Conferma ed esegui'),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        await ref
            .read(activeSyncProvider.notifier)
            .syncPair(pair, confirmMassDelete: true);
      }
      return;
    }

    final text = switch (summary.status) {
      SyncRunStatus.completed =>
        '${pair.name}: ↑${summary.uploaded} ↓${summary.downloaded} ✕${summary.deleted}',
      SyncRunStatus.completedWithWarnings =>
        '${pair.name} completata con avvisi (${summary.errors} errori)',
      SyncRunStatus.failed => summary.errorSummary ?? 'Sincronizzazione fallita',
      SyncRunStatus.cancelled => 'Sincronizzazione annullata',
      _ => 'Esecuzione terminata',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final pairsAsync = ref.watch(pairsProvider);
    final activeSync = ref.watch(activeSyncProvider);
    final pairs = pairsAsync.value ?? const <SyncPairConfig>[];

    final filtered = pairs.where((pair) {
      if (_selectedMode != null && pair.mode != _selectedMode) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return pair.name.toLowerCase().contains(q) ||
          pair.localPath.toLowerCase().contains(q) ||
          pair.driveFolderName.toLowerCase().contains(q) ||
          pair.accountEmail.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Coppie'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(LucideIcons.plus, size: 18),
        label: const Text('Nuova coppia'),
      ),
      body: Column(
        children: [
          if (pairs.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim()),
                decoration: InputDecoration(
                  hintText: 'Cerca coppia, percorso o account…',
                  prefixIcon: Icon(
                    LucideIcons.search,
                    size: 18,
                    color: context.tokens.muted,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Pulisci ricerca',
                          icon: const Icon(LucideIcons.x, size: 17),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                ),
              ),
            ),
            KChipBar(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                KChip(
                  label: 'Tutte',
                  active: _selectedMode == null,
                  onTap: () => setState(() => _selectedMode = null),
                ),
                for (final mode in SyncMode.values)
                  KChip(
                    label: mode.label,
                    active: _selectedMode == mode,
                    onTap: () => setState(
                      () => _selectedMode = _selectedMode == mode ? null : mode,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Expanded(
            child: pairsAsync.isLoading && pairs.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : pairs.isEmpty
                    ? KEmpty(
                        icon: LucideIcons.folderSync,
                        title: 'Nessuna coppia configurata',
                        message:
                            'Collega una cartella del dispositivo a una cartella Google Drive per iniziare.',
                        action: KButton(
                          label: 'Crea prima coppia',
                          icon: LucideIcons.plus,
                          onPressed: () => _openEditor(),
                        ),
                      )
                    : filtered.isEmpty
                        ? KEmpty(
                            compact: true,
                            icon: LucideIcons.searchX,
                            title: 'Nessun risultato',
                            message:
                                'Nessuna coppia corrisponde al filtro selezionato.',
                            action: KGhostButton(
                              label: 'Azzera filtri',
                              icon: LucideIcons.rotateCcw,
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _query = '';
                                  _selectedMode = null;
                                });
                              },
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final pair = filtered[index];
                              final isThisSyncing = activeSync.isRunning &&
                                  activeSync.progress?.pairId == pair.id;
                              return Entrance(
                                index: index,
                                child: PairCard(
                                  pair: pair,
                                  isBusy: activeSync.isBusy,
                                  isSyncingThis: isThisSyncing,
                                  onTap: () => _openEditor(pair),
                                  onToggleEnabled: (value) =>
                                      _toggleEnabled(pair, value),
                                  onPreview: () => _previewPair(pair),
                                  onSync: () => _syncPair(pair),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

Future<bool?> _showDryRunSummarySheet(
  BuildContext context, {
  required SyncPairConfig pair,
  required SyncPlan plan,
}) {
  final deleteCount = plan.deletionsLocal.length + plan.deletionsRemote.length;
  final previewActions = plan.actions.take(25).toList();

  return showAmphionSheet<bool>(
    context,
    title: 'Anteprima · ${pair.name}',
    scrollable: true,
    builder: (sheetContext) {
      final tokens = sheetContext.tokens;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (plan.abortedKillSwitch) ...[
              KCard(
                color: tokens.warning.withValues(alpha: 0.14),
                radius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.shieldAlert,
                          size: 18,
                          color: tokens.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Kill switch attivo',
                            style: AmphionType.title(
                              14.5,
                              weight: 700,
                              color: tokens.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      plan.killSwitchReason ??
                          'Le eliminazioni previste superano la soglia di sicurezza configurata.',
                      style: AmphionType.body(12.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            KCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
              child: KFigureRow(
                children: [
                  KFigure(
                    value: '${plan.uploads.length}',
                    label: 'Upload',
                    tint: tokens.info,
                  ),
                  KFigure(
                    value: '${plan.downloads.length}',
                    label: 'Download',
                    tint: tokens.success,
                  ),
                  KFigure(
                    value: '$deleteCount',
                    label: 'Elimina',
                    tint: deleteCount > 0 ? tokens.danger : null,
                  ),
                  KFigure(
                    value: '${plan.conflicts.length}',
                    label: 'Conflitti',
                    tint: plan.conflicts.isNotEmpty ? tokens.warning : null,
                  ),
                  KFigure(
                    value: '${plan.skippedExcluded}',
                    label: 'Esclusi',
                    tint: tokens.muted,
                  ),
                ],
              ),
            ),
            if (plan.warnings.isNotEmpty) ...[
              const SizedBox(height: 14),
              const KSection('Avvisi'),
              KCard(
                radius: 16,
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final warning in plan.warnings.take(5))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '• $warning',
                          style: AmphionType.body(12, color: tokens.warning),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            KSection(
              plan.actions.isEmpty
                  ? 'Nessuna modifica prevista'
                  : 'Azioni pianificate (${plan.actions.length})',
            ),
            if (plan.actions.isEmpty)
              KCard(
                child: KEmpty(
                  compact: true,
                  icon: LucideIcons.checkCheck,
                  title: 'Tutto è già allineato',
                  message: 'Non sono necessarie modifiche su questa coppia.',
                ),
              )
            else ...[
              KGroup(
                children: [
                  for (final action in previewActions)
                    KTile(
                      icon: _actionIcon(action.type),
                      tint: _actionColor(action.type, tokens),
                      title: action.relativePath,
                      subtitle: action.reason,
                    ),
                ],
              ),
              if (plan.actions.length > previewActions.length)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Altri ${plan.actions.length - previewActions.length} elementi non mostrati…',
                    style: AmphionType.body(12, color: tokens.muted),
                  ),
                ),
            ],
            const SizedBox(height: 18),
            if (plan.abortedKillSwitch)
              KButton(
                label: 'Conferma eliminazioni ed esegui',
                icon: LucideIcons.shieldCheck,
                tone: tokens.warning,
                expand: true,
                onPressed: () => Navigator.of(sheetContext).pop(true),
              )
            else
              KGhostButton(
                label: 'Chiudi anteprima',
                expand: true,
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
          ],
        ),
      );
    },
  );
}

IconData _actionIcon(SyncActionType type) => switch (type) {
      SyncActionType.upload => LucideIcons.upload,
      SyncActionType.download => LucideIcons.download,
      SyncActionType.deleteLocal ||
      SyncActionType.deleteRemote =>
        LucideIcons.trash2,
      SyncActionType.renameLocal ||
      SyncActionType.renameRemote =>
        LucideIcons.pencil,
      SyncActionType.conflict => LucideIcons.gitCompare,
      SyncActionType.collision => LucideIcons.triangleAlert,
      SyncActionType.recordBase => LucideIcons.bookmarkCheck,
      SyncActionType.skip => LucideIcons.skipForward,
    };

Color _actionColor(SyncActionType type, AmphionTokens tokens) => switch (type) {
      SyncActionType.upload => tokens.info,
      SyncActionType.download => tokens.success,
      SyncActionType.deleteLocal ||
      SyncActionType.deleteRemote =>
        tokens.danger,
      SyncActionType.conflict ||
      SyncActionType.collision =>
        tokens.warning,
      _ => tokens.muted,
    };
