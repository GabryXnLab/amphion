/// Scheda compatta di una coppia di sincronizzazione locale ↔ Google Drive.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models.dart';
import '../theme.dart';
import 'kit.dart';

/// Card interattiva per una [SyncPairConfig].
///
/// Mostra nome, account email, percorsi locale ↔ Drive, etichetta della
/// modalità, stato dell'ultima esecuzione, switch di abilitazione e pulsanti
/// rapidi per anteprima (dry-run) e sincronizzazione immediata.
class PairCard extends StatelessWidget {
  const PairCard({
    required this.pair,
    required this.onTap,
    required this.onToggleEnabled,
    required this.onPreview,
    required this.onSync,
    this.isBusy = false,
    this.isSyncingThis = false,
    super.key,
  });

  final SyncPairConfig pair;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleEnabled;
  final VoidCallback onPreview;
  final VoidCallback onSync;
  final bool isBusy;
  final bool isSyncingThis;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final tokens = context.tokens;
    final statusInfo = _statusPresentation(pair.lastStatus, tokens);

    return Opacity(
      opacity: pair.enabled ? 1 : 0.68,
      child: KCard(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _modeIcon(pair.mode),
                    size: 18,
                    color: pair.enabled ? scheme.primary : tokens.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pair.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.title(16, weight: 700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pair.accountEmail.isEmpty
                            ? 'Account non collegato'
                            : pair.accountEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.body(12.5, color: tokens.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: pair.enabled,
                  onChanged: onToggleEnabled,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PathLine(
                    icon: LucideIcons.smartphone,
                    text: pair.localPath,
                    color: scheme.onSurface,
                  ),
                  const SizedBox(height: 6),
                  _PathLine(
                    icon: LucideIcons.cloud,
                    text: pair.driveFolderName.isEmpty
                        ? pair.driveFolderId
                        : pair.driveFolderName,
                    color: tokens.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                KTag(
                  label: pair.mode.label,
                  icon: _modeIcon(pair.mode),
                  dense: true,
                ),
                if (pair.constraints.wifiOnly)
                  KChip(
                    label: 'Solo Wi-Fi',
                    icon: LucideIcons.wifi,
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusInfo.icon, size: 13, color: statusInfo.color),
                    const SizedBox(width: 5),
                    Text(
                      _lastSyncText(pair, statusInfo.label),
                      style: AmphionType.label(
                        size: 11.5,
                        color: statusInfo.color,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (pair.lastError != null && pair.lastError!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                pair.lastError!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AmphionType.body(12, color: tokens.danger),
              ),
            ],
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: KGhostButton(
                    label: 'Anteprima',
                    icon: LucideIcons.eye,
                    height: 40,
                    onPressed: isBusy ? null : onPreview,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KButton(
                    label: isSyncingThis ? 'In corso…' : 'Sincronizza',
                    icon: LucideIcons.refreshCw,
                    height: 40,
                    busy: isSyncingThis,
                    onPressed: isBusy && !isSyncingThis ? null : onSync,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static IconData _modeIcon(SyncMode mode) => switch (mode) {
        SyncMode.twoWay => LucideIcons.arrowLeftRight,
        SyncMode.uploadOnly => LucideIcons.upload,
        SyncMode.uploadThenDelete => LucideIcons.fileUp,
        SyncMode.downloadOnly => LucideIcons.download,
        SyncMode.downloadThenDelete => LucideIcons.fileDown,
        SyncMode.uploadMirror => LucideIcons.copyCheck,
        SyncMode.downloadMirror => LucideIcons.folderSync,
      };

  static String _lastSyncText(SyncPairConfig pair, String statusLabel) {
    final at = pair.lastSyncAt;
    if (at == null) return 'Mai sincronizzata';
    final formatted = DateFormat('dd/MM HH:mm').format(at.toLocal());
    return '$statusLabel · $formatted';
  }

  static ({String label, IconData icon, Color color}) _statusPresentation(
    SyncRunStatus? status,
    AmphionTokens tokens,
  ) =>
      switch (status) {
        SyncRunStatus.running => (
            label: 'In corso',
            icon: LucideIcons.loaderCircle,
            color: tokens.info,
          ),
        SyncRunStatus.completed => (
            label: 'Riuscita',
            icon: LucideIcons.circleCheck,
            color: tokens.success,
          ),
        SyncRunStatus.completedWithWarnings => (
            label: 'Avvisi',
            icon: LucideIcons.triangleAlert,
            color: tokens.warning,
          ),
        SyncRunStatus.failed => (
            label: 'Errore',
            icon: LucideIcons.circleX,
            color: tokens.danger,
          ),
        SyncRunStatus.cancelled => (
            label: 'Annullata',
            icon: LucideIcons.ban,
            color: tokens.muted,
          ),
        SyncRunStatus.abortedKillSwitch => (
            label: 'Bloccata',
            icon: LucideIcons.shieldAlert,
            color: tokens.warning,
          ),
        null => (
            label: 'Mai eseguita',
            icon: LucideIcons.clock,
            color: tokens.muted,
          ),
      };
}

class _PathLine extends StatelessWidget {
  const _PathLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AmphionType.body(12.5, color: color),
            ),
          ),
        ],
      );
}
