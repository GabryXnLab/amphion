/// Schermata Attività con cronologia esecuzioni, log dettagliati e conflitti.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models.dart';
import '../../data/db/database.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/kit.dart';

/// Vista a due segmenti: Cronologia delle sync e coda Conflitti aperti.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final pairs = ref.watch(pairsProvider).value ?? const <SyncPairConfig>[];
    final pairNames = {for (final p in pairs) p.id: p.name};
    final conflicts =
        ref.watch(openConflictsProvider).value ?? const <SyncConflictItem>[];
    final runs =
        ref.watch(recentRunsProvider).value ?? const <SyncRunSummary>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attività'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: KSegmented(
              options: [
                'Cronologia',
                conflicts.isEmpty ? 'Conflitti' : 'Conflitti (${conflicts.length})',
              ],
              icons: const [
                LucideIcons.history,
                LucideIcons.gitCompare,
              ],
              index: _tab,
              onChanged: (value) => setState(() => _tab = value),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? _HistoryTab(runs: runs, pairNames: pairNames)
                : _ConflictsTab(conflicts: conflicts, pairNames: pairNames),
          ),
        ],
      ),
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab({
    required this.runs,
    required this.pairNames,
  });

  final List<SyncRunSummary> runs;
  final Map<String, String> pairNames;

  Future<void> _showRunLogs(
    BuildContext context,
    WidgetRef ref,
    SyncRunSummary run,
    String pairName,
  ) async {
    final runDbId = int.tryParse(run.runId);
    final db = ref.read(databaseProvider);

    await showAmphionSheet<void>(
      context,
      title: 'Log · $pairName',
      scrollable: true,
      builder: (sheetContext) {
        if (runDbId == null) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: KEmpty(
              compact: true,
              icon: LucideIcons.fileText,
              title: 'Log non disponibili',
            ),
          );
        }
        return FutureBuilder<List<SyncLog>>(
          future: db.getLogsForRun(runDbId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final logs = snapshot.data ?? const <SyncLog>[];
            if (logs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: KEmpty(
                  compact: true,
                  icon: LucideIcons.scrollText,
                  title: 'Nessun dettaglio registrato',
                  message: 'Questa esecuzione non ha generato voci di log.',
                ),
              );
            }
            final tokens = context.tokens;
            final timeFmt = DateFormat('HH:mm:ss');
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.62,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                itemCount: logs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final log = logs[index];
                  final (icon, color) = switch (log.level.toLowerCase()) {
                    'error' => (LucideIcons.circleX, tokens.danger),
                    'warn' || 'warning' => (
                        LucideIcons.triangleAlert,
                        tokens.warning,
                      ),
                    _ => (LucideIcons.info, tokens.info),
                  };
                  return KCard(
                    radius: 14,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, size: 16, color: color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      log.path ?? log.action ?? log.level,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AmphionType.label(
                                        size: 12.5,
                                        color: context.colors.onSurface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    timeFmt.format(log.createdAt.toLocal()),
                                    style: AmphionType.figure(
                                      11,
                                      color: tokens.muted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                log.message,
                                style: AmphionType.body(
                                  12,
                                  color: tokens.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (runs.isEmpty) {
      return const KEmpty(
        icon: LucideIcons.history,
        title: 'Nessuna esecuzione',
        message: 'Qui compariranno tutte le sincronizzazioni completate.',
      );
    }

    final tokens = context.tokens;
    final dateFmt = DateFormat('dd/MM/yyyy HH:mm');

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: runs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final run = runs[index];
        final pairName = pairNames[run.pairId] ?? 'Coppia rimossa';
        final (icon, color, statusText) = switch (run.status) {
          SyncRunStatus.running => (
              LucideIcons.loaderCircle,
              tokens.info,
              'In corso',
            ),
          SyncRunStatus.completed => (
              LucideIcons.circleCheck,
              tokens.success,
              'Completata',
            ),
          SyncRunStatus.completedWithWarnings => (
              LucideIcons.triangleAlert,
              tokens.warning,
              'Con avvisi',
            ),
          SyncRunStatus.failed => (
              LucideIcons.circleX,
              tokens.danger,
              'Fallita',
            ),
          SyncRunStatus.cancelled => (
              LucideIcons.ban,
              tokens.muted,
              'Annullata',
            ),
          SyncRunStatus.abortedKillSwitch => (
              LucideIcons.shieldAlert,
              tokens.warning,
              'Kill switch',
            ),
        };

        return Entrance(
          index: index,
          child: KCard(
            onTap: () => _showRunLogs(context, ref, run, pairName),
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 17, color: color),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        pairName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.title(15, weight: 700),
                      ),
                    ),
                    if (run.isDryRun) ...[
                      const KTag(label: 'Anteprima', dense: true),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      statusText,
                      style: AmphionType.label(size: 11.5, color: color),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  dateFmt.format(run.startedAt.toLocal()),
                  style: AmphionType.body(12, color: tokens.muted),
                ),
                const SizedBox(height: 12),
                KFigureRow(
                  children: [
                    KFigure(
                      value: '${run.uploaded}',
                      label: 'Up',
                      size: 16,
                      tint: tokens.info,
                    ),
                    KFigure(
                      value: '${run.downloaded}',
                      label: 'Down',
                      size: 16,
                      tint: tokens.success,
                    ),
                    KFigure(
                      value: '${run.deleted}',
                      label: 'Del',
                      size: 16,
                      tint: run.deleted > 0 ? tokens.danger : null,
                    ),
                    KFigure(
                      value: '${run.errors}',
                      label: 'Err',
                      size: 16,
                      tint: run.errors > 0 ? tokens.warning : null,
                    ),
                  ],
                ),
                if (run.errorSummary != null &&
                    run.errorSummary!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    run.errorSummary!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AmphionType.body(12, color: tokens.danger),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConflictsTab extends ConsumerWidget {
  const _ConflictsTab({
    required this.conflicts,
    required this.pairNames,
  });

  final List<SyncConflictItem> conflicts;
  final Map<String, String> pairNames;

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    SyncConflictItem conflict,
    String choice,
    String label,
  ) async {
    final pair = await ref.read(databaseProvider).getPairById(conflict.pairId);
    if (!context.mounted) return;
    if (pair == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Coppia associata al conflitto non trovata.'),
        ),
      );
      return;
    }
    await ref.read(activeSyncProvider.notifier).resolveConflict(
          conflict,
          pair,
          choice,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Conflitto risolto: $label'),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (conflicts.isEmpty) {
      return const KEmpty(
        icon: LucideIcons.circleCheckBig,
        title: 'Nessun conflitto aperto',
        message: 'Tutti i file risultano allineati senza ambiguità.',
      );
    }

    final tokens = context.tokens;
    final activeSync = ref.watch(activeSyncProvider);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: conflicts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final conflict = conflicts[index];
        final pairName = pairNames[conflict.pairId] ?? 'Coppia';

        return Entrance(
          index: index,
          child: KCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.gitCompare,
                      size: 17,
                      color: tokens.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        conflict.relativePath,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.title(14.5, weight: 700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  pairName,
                  style: AmphionType.body(12, color: tokens.muted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ConflictSideBox(
                        icon: LucideIcons.smartphone,
                        title: 'Locale',
                        sizeBytes: conflict.localSize,
                        modifiedMs: conflict.localModifiedMs,
                        md5: conflict.localMd5,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ConflictSideBox(
                        icon: LucideIcons.cloud,
                        title: 'Remoto',
                        sizeBytes: conflict.remoteSize,
                        modifiedMs: conflict.remoteModifiedMs,
                        md5: conflict.remoteMd5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: KGhostButton(
                        label: 'Tieni locale',
                        height: 38,
                        onPressed: activeSync.isBusy
                            ? null
                            : () => _resolve(
                                  context,
                                  ref,
                                  conflict,
                                  'local',
                                  'Tieni locale',
                                ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: KGhostButton(
                        label: 'Tieni remoto',
                        height: 38,
                        onPressed: activeSync.isBusy
                            ? null
                            : () => _resolve(
                                  context,
                                  ref,
                                  conflict,
                                  'remote',
                                  'Tieni remoto',
                                ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KButton(
                  label: 'Tieni entrambi',
                  icon: LucideIcons.copy,
                  height: 40,
                  expand: true,
                  onPressed: activeSync.isBusy
                      ? null
                      : () => _resolve(
                            context,
                            ref,
                            conflict,
                            'both',
                            'Tieni entrambi',
                          ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConflictSideBox extends StatelessWidget {
  const _ConflictSideBox({
    required this.icon,
    required this.title,
    required this.sizeBytes,
    required this.modifiedMs,
    required this.md5,
  });

  final IconData icon;
  final String title;
  final int? sizeBytes;
  final int? modifiedMs;
  final String? md5;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dateText = modifiedMs == null
        ? '—'
        : DateFormat('dd/MM HH:mm').format(
            DateTime.fromMillisecondsSinceEpoch(modifiedMs!).toLocal(),
          );
    final sizeText = sizeBytes == null ? '—' : _fmtSize(sizeBytes!);
    final hashText = (md5 != null && md5!.length >= 8)
        ? md5!.substring(0, 8)
        : (md5 ?? '—');

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13.5, color: tokens.muted),
              const SizedBox(width: 6),
              Text(title, style: AmphionType.label(size: 12)),
            ],
          ),
          const SizedBox(height: 6),
          Text(sizeText, style: AmphionType.title(13.5, weight: 700)),
          const SizedBox(height: 2),
          Text(dateText, style: AmphionType.body(11.5, color: tokens.muted)),
          const SizedBox(height: 2),
          Text(
            'md5 $hashText',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AmphionType.body(11, color: tokens.muted),
          ),
        ],
      ),
    );
  }

  static String _fmtSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    if (mb < 1024) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb / 1024).toStringAsFixed(2)} GB';
  }
}
