/// Schermata Home di Amphion con metriche rapide, calendario e ultime esecuzioni.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models.dart';
import '../../sync/providers.dart';
import '../theme.dart';
import '../widgets/charts.dart';
import '../widgets/kit.dart';

/// Cruscotto sintetico dello stato di sincronizzazione.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    this.onOpenPairs,
    this.onOpenActivity,
    this.onOpenSettings,
    super.key,
  });

  final VoidCallback? onOpenPairs;
  final VoidCallback? onOpenActivity;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairsAsync = ref.watch(pairsProvider);
    final accountsAsync = ref.watch(accountsProvider);
    final conflictsAsync = ref.watch(openConflictsProvider);
    final runsAsync = ref.watch(recentRunsProvider);
    final activeSync = ref.watch(activeSyncProvider);

    final pairs = pairsAsync.value ?? const <SyncPairConfig>[];
    final accounts = accountsAsync.value ?? const <DriveAccountInfo>[];
    final conflicts = conflictsAsync.value ?? const <SyncConflictItem>[];
    final runs = runsAsync.value ?? const <SyncRunSummary>[];

    final enabledPairs = pairs.where((p) => p.enabled).length;
    final reauthAccounts = accounts.where((a) => a.needsReauth).toList();
    final pairNames = {for (final p in pairs) p.id: p.name};

    final now = DateTime.now();
    final cutoff24h = now.subtract(const Duration(hours: 24));
    var files24h = 0;
    var bytesUp24h = 0;
    var bytesDown24h = 0;
    final perDay = <DateTime, int>{};

    for (final run in runs) {
      if (run.isDryRun) continue;
      final localDate = run.startedAt.toLocal();
      final dayKey = DateTime(localDate.year, localDate.month, localDate.day);
      final moved = run.uploaded + run.downloaded + run.deleted;
      if (moved > 0) {
        perDay[dayKey] = (perDay[dayKey] ?? 0) + moved;
      }
      if (localDate.isAfter(cutoff24h)) {
        files24h += run.uploaded + run.downloaded;
        bytesUp24h += run.bytesUp;
        bytesDown24h += run.bytesDown;
      }
    }

    final latestRuns = runs.take(3).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Amphion'),
        actions: [
          if (activeSync.isRunning)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Center(
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.colors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          if (reauthAccounts.isNotEmpty) ...[
            Entrance(
              index: 0,
              child: _ReauthBanner(
                count: reauthAccounts.length,
                email: reauthAccounts.first.email,
                onTap: onOpenSettings,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (activeSync.lastError != null &&
              activeSync.lastError!.trim().isNotEmpty) ...[
            Entrance(
              index: 0,
              child: KCard(
                color: context.tokens.danger.withValues(alpha: 0.12),
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.circleAlert,
                      size: 18,
                      color: context.tokens.danger,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        activeSync.lastError!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.body(
                          12.5,
                          color: context.tokens.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (pairs.isEmpty) ...[
            Entrance(
              index: 0,
              child: KCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.cloudDownload,
                          size: 19,
                          color: context.colors.primary,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Inizia su questo dispositivo',
                            style: AmphionType.title(15, weight: 700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Recupera le tue routine salvate su Hestia oppure scegli subito una cartella Drive da sincronizzare.',
                      style: AmphionType.body(12.5, color: context.tokens.muted),
                    ),
                    const SizedBox(height: 14),
                    KButton(
                      label: 'Accedi con Hestia / Recupera routine',
                      icon: LucideIcons.logIn,
                      expand: true,
                      onPressed: onOpenSettings,
                    ),
                    const SizedBox(height: 8),
                    KGhostButton(
                      label: 'Scegli cartella Drive',
                      icon: LucideIcons.folderSync,
                      expand: true,
                      onPressed: onOpenPairs,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Entrance(
            index: 1,
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    value: '$enabledPairs',
                    label: 'Coppie attive',
                    hint: 'su ${pairs.length} totali',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    value: '$files24h',
                    label: 'File (24h)',
                    hint: 'caricati e scaricati',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Entrance(
            index: 2,
            child: KCard(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
              child: KFigureRow(
                children: [
                  KFigure(
                    value: '${conflicts.length}',
                    label: 'Conflitti',
                    tint: conflicts.isNotEmpty
                        ? context.tokens.warning
                        : context.colors.onSurface,
                  ),
                  KFigure(
                    value: _formatBytes(bytesUp24h),
                    label: 'Upload 24h',
                  ),
                  KFigure(
                    value: _formatBytes(bytesDown24h),
                    label: 'Download 24h',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Entrance(
            index: 3,
            child: KButton(
              label: activeSync.isRunning
                  ? 'Sincronizzazione in corso…'
                  : 'Sincronizza tutte le coppie',
              icon: LucideIcons.refreshCw,
              expand: true,
              busy: activeSync.isRunning,
              onPressed: enabledPairs == 0 || activeSync.isBusy
                  ? null
                  : () => ref.read(activeSyncProvider.notifier).syncAll(),
            ),
          ),
          const SizedBox(height: 16),
          Entrance(
            index: 4,
            child: KCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Attività recente',
                    style: AmphionType.title(15, weight: 700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'File sincronizzati negli ultimi 90 giorni',
                    style: AmphionType.body(12, color: context.tokens.muted),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 118,
                    child: ActivityCalendar(
                      perDay: perDay,
                      days: 90,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Entrance(
            index: 5,
            child: KSection(
              'Ultime esecuzioni',
              trailing: TextButton(
                onPressed: onOpenActivity,
                child: const Text('Vedi tutte'),
              ),
            ),
          ),
          if (latestRuns.isEmpty)
            Entrance(
              index: 6,
              child: KCard(
                child: KEmpty(
                  compact: true,
                  icon: LucideIcons.history,
                  title: 'Nessuna sincronizzazione ancora',
                  message: pairs.isEmpty
                      ? 'Aggiungi una coppia per iniziare a sincronizzare le tue cartelle.'
                      : 'Premi il pulsante qui sopra per avviare la prima sincronizzazione.',
                  action: pairs.isEmpty && onOpenPairs != null
                      ? KGhostButton(
                          label: 'Vai alle coppie',
                          icon: LucideIcons.folderSync,
                          onPressed: onOpenPairs,
                        )
                      : null,
                ),
              ),
            )
          else
            Entrance(
              index: 6,
              child: KGroup(
                children: [
                  for (final run in latestRuns)
                    _RunPreviewTile(
                      run: run,
                      pairName: pairNames[run.pairId] ?? 'Coppia rimossa',
                      onTap: onOpenActivity,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReauthBanner extends StatelessWidget {
  const _ReauthBanner({
    required this.count,
    required this.email,
    required this.onTap,
  });

  final int count;
  final String email;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final warning = context.tokens.warning;
    final message = count == 1
        ? 'Ricollega $email per riprendere la sincronizzazione.'
        : '$count account richiedono una nuova autenticazione Google.';

    return KCard(
      onTap: onTap,
      color: warning.withValues(alpha: 0.14),
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(LucideIcons.shieldAlert, size: 19, color: warning),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Accesso Google scaduto',
                  style: AmphionType.title(14, weight: 700, color: warning),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AmphionType.body(12.5, color: context.colors.onSurface),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, size: 18, color: warning),
        ],
      ),
    );
  }
}

class _RunPreviewTile extends StatelessWidget {
  const _RunPreviewTile({
    required this.run,
    required this.pairName,
    this.onTap,
  });

  final SyncRunSummary run;
  final String pairName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (icon, color, statusLabel) = switch (run.status) {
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
    final date = DateFormat('dd/MM HH:mm').format(run.startedAt.toLocal());
    final subtitle = run.isDryRun
        ? 'Anteprima · $date'
        : '$statusLabel · ↑${run.uploaded} ↓${run.downloaded} ✕${run.deleted} · $date';

    return KTile(
      icon: icon,
      tint: color,
      title: pairName,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Icon(
        LucideIcons.chevronRight,
        size: 16,
        color: tokens.muted,
      ),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(kb >= 100 ? 0 : 1)} KB';
  final mb = kb / 1024;
  if (mb < 1024) return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
  final gb = mb / 1024;
  return '${gb.toStringAsFixed(gb >= 100 ? 0 : 1)} GB';
}
