/// Entrypoint principale e di background di Amphion.
library;

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/sync/background.dart';
import 'src/sync/providers.dart';
import 'src/ui/app_shell.dart';
import 'src/ui/theme.dart';

/// Avvia la sincronizzazione headless pianificata dall'engine Android.
@pragma('vm:entry-point')
Future<void> backgroundSyncMain() async {
  await runBackgroundSyncEntrypoint();
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: AmphionApp(),
    ),
  );
}

/// Applicazione radice configurata con Material 3, Figtree e colori dinamici.
class AmphionApp extends ConsumerWidget {
  const AmphionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final seed = lightDynamic?.primary;
        return MaterialApp(
          title: 'Amphion',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: amphionTheme(Brightness.light, seed),
          darkTheme: amphionTheme(Brightness.dark, seed),
          home: const AppShell(),
        );
      },
    );
  }
}
