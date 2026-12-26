/// Selettore bottom-sheet per navigare le cartelle di Google Drive un livello
/// alla volta, creare nuove cartelle e confermare la destinazione.
library;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../drive/drive_auth.dart';
import '../../drive/drive_client.dart';
import '../../drive/drive_models.dart';
import '../theme.dart';
import 'kit.dart';

/// Esito confermato dalla selezione di una cartella su Google Drive.
class DrivePickerResult {
  const DrivePickerResult({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;
}

/// Apre il foglio modale di scelta cartella Google Drive per [accountEmail].
Future<DrivePickerResult?> showDrivePickerSheet(
  BuildContext context, {
  required DriveAuth driveAuth,
  required String accountEmail,
  String initialFolderId = 'root',
  String initialFolderName = 'Il mio Drive',
}) =>
    showAmphionSheet<DrivePickerResult>(
      context,
      title: 'Cartella Google Drive',
      scrollable: true,
      builder: (context) => _DrivePickerBody(
        driveAuth: driveAuth,
        accountEmail: accountEmail,
        initialFolderId: initialFolderId,
        initialFolderName: initialFolderName,
      ),
    );

class _DrivePickerBody extends StatefulWidget {
  const _DrivePickerBody({
    required this.driveAuth,
    required this.accountEmail,
    required this.initialFolderId,
    required this.initialFolderName,
  });

  final DriveAuth driveAuth;
  final String accountEmail;
  final String initialFolderId;
  final String initialFolderName;

  @override
  State<_DrivePickerBody> createState() => _DrivePickerBodyState();
}

class _DrivePickerBodyState extends State<_DrivePickerBody> {
  late final DriveClient _client;
  late final List<DrivePickerResult> _stack;

  List<DriveFolderEntry> _folders = const [];
  bool _loading = true;
  bool _creating = false;
  String? _error;

  DrivePickerResult get _current => _stack.last;

  @override
  void initState() {
    super.initState();
    _client = DriveClient(
      tokenProvider: ({bool forceRefresh = false}) =>
          widget.driveAuth.tokenForAccount(
        widget.accountEmail,
        forceRefresh: forceRefresh,
        promptIfUnauthorized: true,
      ),
    );
    _stack = [
      const DrivePickerResult(id: 'root', name: 'Il mio Drive'),
    ];
    if (widget.initialFolderId != 'root' &&
        widget.initialFolderId.isNotEmpty) {
      _stack.add(
        DrivePickerResult(
          id: widget.initialFolderId,
          name: widget.initialFolderName.isEmpty
              ? widget.initialFolderId
              : widget.initialFolderName,
        ),
      );
    }
    _loadCurrent();
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final children = await _client.listChildren(_current.id);
      final dirs = children.where((e) => e.isDir && !e.trashed).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (!mounted) return;
      setState(() {
        _folders = dirs;
        _loading = false;
      });
    } on Object catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString();
        _loading = false;
      });
    }
  }

  void _enterFolder(DriveFolderEntry entry) {
    setState(() {
      _stack.add(DrivePickerResult(id: entry.id, name: entry.name));
    });
    _loadCurrent();
  }

  void _jumpToCrumb(int index) {
    if (index >= _stack.length - 1) return;
    setState(() {
      _stack.removeRange(index + 1, _stack.length);
    });
    _loadCurrent();
  }

  Future<void> _createFolder() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nuova cartella'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Nome della cartella',
          ),
          onSubmitted: (value) =>
              Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Crea'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || !mounted) return;

    setState(() => _creating = true);
    try {
      final created = await _client.createFolder(name, _current.id);
      if (!mounted) return;
      setState(() {
        _creating = false;
        _stack.add(DrivePickerResult(id: created.id, name: created.name));
      });
      await _loadCurrent();
    } on Object catch (err) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _error = 'Impossibile creare la cartella: $err';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final scheme = context.colors;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.68,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _stack.length,
                separatorBuilder: (_, _) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 14,
                    color: tokens.muted,
                  ),
                ),
                itemBuilder: (context, index) {
                  final crumb = _stack[index];
                  final isLast = index == _stack.length - 1;
                  return KChip(
                    label: crumb.name,
                    icon: index == 0 ? LucideIcons.hardDrive : LucideIcons.folder,
                    active: isLast,
                    onTap: () => _jumpToCrumb(index),
                  );
                },
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? KEmpty(
                        compact: true,
                        icon: LucideIcons.cloudOff,
                        title: 'Lettura non riuscita',
                        message: _error,
                        action: KRetryButton(
                          label: 'Riprova',
                          filled: true,
                          onPressed: _loadCurrent,
                        ),
                      )
                    : _folders.isEmpty
                        ? KEmpty(
                            compact: true,
                            icon: LucideIcons.folderOpen,
                            title: 'Nessuna sottocartella',
                            message:
                                'Puoi usare "${_current.name}" o crearne una nuova.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            itemCount: _folders.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final folder = _folders[index];
                              return KCard(
                                padding: EdgeInsets.zero,
                                radius: 16,
                                child: KTile(
                                  icon: LucideIcons.folder,
                                  title: folder.name,
                                  tint: scheme.onSurface,
                                  trailing: Icon(
                                    LucideIcons.chevronRight,
                                    size: 17,
                                    color: tokens.muted,
                                  ),
                                  onTap: () => _enterFolder(folder),
                                ),
                              );
                            },
                          ),
          ),
          Divider(height: 1, color: tokens.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Row(
              children: [
                KIconAction(
                  icon: LucideIcons.folderPlus,
                  tooltip: 'Crea cartella',
                  onPressed: _loading || _creating ? null : _createFolder,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KButton(
                    label: 'Usa "${_current.name}"',
                    icon: LucideIcons.check,
                    busy: _creating,
                    onPressed: () => Navigator.of(context).pop(_current),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
