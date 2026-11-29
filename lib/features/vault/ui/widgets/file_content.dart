import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../design/bv_colors.dart';
import '../../../../design/bv_layout.dart';
import '../../../../design/bv_icons.dart';
import '../../data/file_item.dart';
import '../../logic/vault_cubit.dart';
import 'file_icon.dart';
import 'media_player.dart';

/// Decrypts one file into memory and shows it: zoomable image, PDF, text,
/// or a message for types the app can't show. Nothing is written to disk
/// or handed to another app.
class FileContent extends StatefulWidget {
  /// Creates the view for [item].
  const FileContent({
    super.key,
    required this.item,
    this.onZoomChanged,
    this.active = true,
    this.onDark = false,
  });

  /// The file to show.
  final FileItem item;

  /// Called when an image is zoomed in (`true`) or back to fit (`false`).
  final ValueChanged<bool>? onZoomChanged;

  /// Whether this content is on screen (videos pause when not).
  final bool active;

  /// Shown on the dark photo-viewer background.
  final bool onDark;

  /// Files above this size aren't decrypted for preview.
  static const int maxPreviewSize = 200 * 1024 * 1024;

  /// Text files above this size aren't shown.
  static const int maxTextPreviewSize = 5 * 1024 * 1024;

  @override
  State<FileContent> createState() => _FileContentState();
}

class _FileContentState extends State<FileContent> {
  Future<Uint8List>? _bytes;
  final TransformationController _transform = TransformationController();
  bool _zoomed = false;
  Offset _doubleTapAt = Offset.zero;

  static const double _doubleTapScale = 2.5;

  bool get _previewable {
    final item = widget.item;
    if (item.size > FileContent.maxPreviewSize) return false;
    if (item.isText) return item.size <= FileContent.maxTextPreviewSize;
    return item.isImage || item.isPdf;
  }

  @override
  void initState() {
    super.initState();
    if (_previewable) {
      _bytes = context.read<VaultCubit>().repository.readContent(widget.item);
    }
    _transform.addListener(_onTransform);
  }

  void _onTransform() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged?.call(zoomed);
  }

  void _toggleZoom() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    // Zoom in around the tapped point.
    final p = _doubleTapAt;
    _transform.value =
        Matrix4.diagonal3Values(_doubleTapScale, _doubleTapScale, 1)
          ..setTranslationRaw(
            -p.dx * (_doubleTapScale - 1),
            -p.dy * (_doubleTapScale - 1),
            0,
          );
  }

  @override
  void dispose() {
    _transform
      ..removeListener(_onTransform)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = widget.item;
    // Videos and audio stream chunk by chunk, whatever their size.
    if (item.isMedia) return MediaPlayer(item: item, active: widget.active);
    final onDark = widget.onDark;
    final bytes = _bytes;
    if (bytes == null) {
      return _Message(
        item: item,
        onDark: onDark,
        text: item.size > FileContent.maxPreviewSize
            ? l10n.fileTooLargeToPreview
            : l10n.fileNoPreview,
      );
    }
    return FutureBuilder<Uint8List>(
      future: bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _Message(
            item: item,
            onDark: onDark,
            text: l10n.fileOpenFailed,
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        if (item.isImage) {
          return GestureDetector(
            onDoubleTapDown: (details) => _doubleTapAt = details.localPosition,
            onDoubleTap: _toggleZoom,
            child: InteractiveViewer(
              transformationController: _transform,
              maxScale: 8,
              // Only pan when zoomed in, so horizontal swipes reach the
              // photo pager at normal size.
              panEnabled: _zoomed,
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(onDark ? 0 : 4),
                  child: Image.memory(
                    data,
                    gaplessPlayback: true,
                    errorBuilder: (context, _, _) => _Message(
                      item: item,
                      onDark: onDark,
                      text: l10n.fileOpenFailed,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        if (item.isPdf) {
          final c = context.bv;
          return PdfViewer.data(
            data,
            sourceName: item.id,
            params: PdfViewerParams(
              backgroundColor: c.surface2,
              margin: 14,
              pageDropShadow: const BoxShadow(
                color: Color.fromRGBO(0, 14, 70, .18),
                offset: Offset(0, 4),
                blurRadius: 14,
              ),
              // No selecting (and therefore copying) text out of the vault.
              textSelectionParams: const PdfTextSelectionParams(enabled: false),
            ),
          );
        }
        final c = context.bv;
        return SingleChildScrollView(
          padding: BvLayout.horizontal(
            context,
            BvLayout.editor,
          ).copyWith(top: 8, bottom: 24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            // Plain Text, not SelectableText: no copying out of the vault.
            child: Text(
              utf8.decode(data, allowMalformed: true),
              style: TextStyle(fontSize: 16, height: 1.55, color: c.text),
            ),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.item, required this.text, this.onDark = false});

  final FileItem item;
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final fg = onDark ? Colors.white : c.text;
    final muted = onDark ? BvColors.viewerMuted : c.muted;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: onDark ? const Color(0xFF0A1D5C) : c.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: FileIcon(
                item: item,
                size: 32,
                color: onDark ? Colors.white : c.primaryText,
              ),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 290),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15.5, height: 1.45, color: fg),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BvIcon(BvIcons.lock, size: 14, color: muted),
                const SizedBox(width: 6),
                Text(
                  'AES-256-GCM',
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
