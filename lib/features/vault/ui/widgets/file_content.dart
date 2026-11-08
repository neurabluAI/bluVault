import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../l10n/generated/app_localizations.dart';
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
  });

  /// The file to show.
  final FileItem item;

  /// Called when an image is zoomed in (`true`) or back to fit (`false`).
  final ValueChanged<bool>? onZoomChanged;

  /// Whether this content is on screen (videos pause when not).
  final bool active;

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
    final bytes = _bytes;
    if (bytes == null) {
      return _Message(
        item: item,
        text: item.size > FileContent.maxPreviewSize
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
                child: Image.memory(
                  data,
                  gaplessPlayback: true,
                  errorBuilder: (context, _, _) =>
                      _Message(item: item, text: l10n.fileOpenFailed),
                ),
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
