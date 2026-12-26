/// Guscio principale dell'applicazione a 4 schede con banner di sync attiva.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:metron_core/metron_core.dart';

import '../core/models.dart';
import '../sync/providers.dart';
import 'screens/activity_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/pairs_screen.dart';
import 'screens/settings_screen.dart';
import 'theme.dart';

/// Navigazione radice a 4 tab: Home, Coppie, Attività e Impostazioni.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final activeSync = ref.watch(activeSyncProvider);
    final conflictsAsync = ref.watch(openConflictsProvider);
    final openConflictsCount = conflictsAsync.value?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: activeSync.isRunning
                  ? _ActiveSyncBanner(
                      key: const ValueKey('active-sync-banner'),
                      progress: activeSync.progress,
                      message: activeSync.lastMessage,
                      onCancel: () =>
                          ref.read(activeSyncProvider.notifier).cancelActive(),
                    )
                  : const SizedBox.shrink(key: ValueKey('no-sync-banner')),
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  DashboardScreen(
                    onOpenPairs: () => setState(() => _index = 1),
                    onOpenActivity: () => setState(() => _index = 2),
                    onOpenSettings: () => setState(() => _index = 3),
                  ),
                  const PairsScreen(),
                  const ActivityScreen(),
                  const SettingsScreen(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        backgroundColor: context.colors.surfaceContainerLow,
        indicatorColor: context.colors.primary.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        destinations: [
          const NavigationDestination(
            icon: Icon(LucideIcons.layoutDashboard, size: 20),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.folderSync, size: 20),
            label: 'Coppie',
          ),
          NavigationDestination(
            icon: openConflictsCount > 0
                ? Badge(
                    label: Text('$openConflictsCount'),
                    backgroundColor: context.tokens.warning,
                    textColor: Color(
                      pickContrastingColor(context.tokens.warning.toARGB32()),
                    ),
                    child: const Icon(LucideIcons.activity, size: 20),
                  )
                : const Icon(LucideIcons.activity, size: 20),
            label: 'Attività',
          ),
          const NavigationDestination(
            icon: Icon(LucideIcons.settings, size: 20),
            label: 'Impostazioni',
          ),
        ],
      ),
    );
  }
}

class _ActiveSyncBanner extends StatelessWidget {
  const _ActiveSyncBanner({
    required this.progress,
    required this.message,
    required this.onCancel,
    super.key,
  });

  final SyncProgress? progress;
  final String? message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final tokens = context.tokens;
    final total = progress?.totalFiles ?? 0;
    final done = progress?.doneFiles ?? 0;
    final ratio = total > 0 ? done / total : 0.0;
    final title = progress?.pairName ?? 'Sincronizzazione in corso';
    final detail = progress?.currentFile ?? message ?? progress?.phase ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: KCard(
        color: scheme.surfaceContainerHigh,
        radius: 18,
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  LucideIcons.refreshCw,
                  size: 16,
                  color: scheme.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AmphionType.title(13.5, weight: 700),
                      ),
                      if (detail.isNotEmpty)
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AmphionType.body(11.5, color: tokens.muted),
                        ),
                    ],
                  ),
                ),
                if (total > 0) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$done/$total',
                    style: AmphionType.figure(12, color: tokens.muted),
                  ),
                ],
                TextButton(
                  onPressed: onCancel,
                  child: const Text('Annulla'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            KProgress(value: total > 0 ? ratio : 0.15),
          ],
        ),
      ),
    );
  }
}
