import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../utils/format.dart';
import '../data/file_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/file_icon.dart';
import 'widgets/secure_text_input.dart';

enum _MenuAction { rename, move, delete }

/// Shows a photo or file in the app. Content is decrypted into memory only
/// and never written to disk or handed to another app.
class FileViewerScreen extends StatelessWidget {
  /// Creates the viewer for the item with [itemId].
  const FileViewerScreen({super.key, required this.itemId});

  /// Id of the file item.
  final String itemId;

  /// Files above this size aren't decrypted for preview.
  static const int maxPreviewSize = 200 * 1024 * 1024;

  /// Text files above this size aren't shown.
  static const int maxTextPreviewSize = 5 * 1024 * 1024;

  Future<void> _rename(BuildContext context, FileItem item) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: item.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.fileRenameTitle),
        content: NoCopyShortcuts(
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.fileNameHint),
            enableSuggestions: false,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            contextMenuBuilder: secureContextMenuBuilder,
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty || trimmed == item.name || !context.mounted) return;
    await context.read<VaultCubit>().updateFile(item, name: trimmed);
  }

  Future<void> _delete(BuildContext context, FileItem item) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.fileDelete),
        content: Text(l10n.fileDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final vault = context.read<VaultCubit>();
    Navigator.of(context).pop();
    await vault.delete(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = context.select(
      (VaultCubit c) => c.state.items
          .whereType<FileItem>()
          .where((i) => i.id == itemId)
          .firstOrNull,
    );
    if (item == null) return const Scaffold();
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Text(item.name, overflow: TextOverflow.ellipsis),
        actions: [
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => switch (action) {
              _MenuAction.rename => _rename(context, item),
              _MenuAction.move => context.read<VaultCubit>().updateFile(
                item,
                kind: item.kind == FileKind.photo
                    ? FileKind.document
                    : FileKind.photo,
              ),
              _MenuAction.delete => _delete(context, item),
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _MenuAction.rename,
                child: Text(l10n.fileRename),
              ),
              PopupMenuItem(
                value: _MenuAction.move,
                child: Text(
                  item.kind == FileKind.photo
                      ? l10n.fileMoveToFiles
                      : l10n.fileMoveToPhotos,
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.delete,
                child: Text(l10n.fileDelete),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _Content(key: ValueKey(item.id), item: item),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              l10n.fileDetails(
                typeLabel(item.mimeType, item.name),
                formatBytes(item.size, locale),
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _Content extends StatefulWidget {
  const _Content({super.key, required this.item});

  final FileItem item;

  @override
  State<_Content> createState() => _ContentState();
}

class _ContentState extends State<_Content> {
  Future<Uint8List>? _bytes;

  bool get _previewable {
    final item = widget.item;
    if (item.size > FileViewerScreen.maxPreviewSize) return false;
    if (item.isText) return item.size <= FileViewerScreen.maxTextPreviewSize;
    return item.isImage || item.isPdf;
  }

  @override
  void initState() {
    super.initState();
    if (_previewable) {
      _bytes = context.read<VaultCubit>().repository.readContent(widget.item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = widget.item;
    final bytes = _bytes;
    if (bytes == null) {
      return _Message(
        item: item,
        text: item.size > FileViewerScreen.maxPreviewSize
            ? l10n.fileTooLargeToPreview
            : l10n.fileNoPreview,
      );
    }
    return FutureBuilder<Uint8List>(
      future: bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _Message(item: item, text: l10n.fileOpenFailed);
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (item.isImage) {
          return InteractiveViewer(
            maxScale: 8,
            child: Center(
              child: Image.memory(
                data,
                errorBuilder: (context, _, _) =>
                    _Message(item: item, text: l10n.fileOpenFailed),
              ),
            ),
          );
        }
        if (item.isPdf) {
          return PdfViewer.data(
            data,
            sourceName: item.id,
            params: const PdfViewerParams(
              // No selecting (and therefore copying) text out of the vault.
              textSelectionParams: PdfTextSelectionParams(enabled: false),
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          // Plain Text, not SelectableText: no copying out of the vault.
          child: Text(
            utf8.decode(data, allowMalformed: true),
            style: const TextStyle(fontFamily: 'monospace'),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.item, required this.text});

  final FileItem item;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FileIcon(item: item, size: 64),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
