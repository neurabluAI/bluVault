import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/file_item.dart';
import '../../data/media_server.dart';
import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/widgets/bv_nav_bar.dart';
import 'file_icon.dart';

/// Plays a video or audio file from the vault.
///
/// The decrypted stream comes from [MediaServer] on 127.0.0.1, so nothing
/// is written to disk. Playback pauses when [active] becomes false (e.g.
/// swiped away in the photo viewer).
class MediaPlayer extends StatefulWidget {
  /// Creates the player for [item].
  const MediaPlayer({super.key, required this.item, this.active = true});

  /// The video or audio file.
  final FileItem item;

  /// Whether this player is on screen.
  final bool active;

  @override
  State<MediaPlayer> createState() => _MediaPlayerState();
}

class _MediaPlayerState extends State<MediaPlayer> {
  VideoPlayerController? _controller;
  Uri? _url;
  bool _failed = false;
  bool _showControls = true;
  late final MediaServer _server;

  @override
  void initState() {
    super.initState();
    _server = context.read<MediaServer>();
    _open();
  }

  Future<void> _open() async {
    try {
      final url = await _server.urlFor(widget.item);
      if (!mounted) {
        _server.release(url);
        return;
      }
      _url = url;
      final controller = VideoPlayerController.networkUrl(url);
      _controller = controller;
      controller.addListener(_onTick);
      await controller.initialize();
      if (mounted) setState(() {});
    } on Object catch (e) {
      developer.log('Playback failed', name: 'media', error: e);
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(MediaPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active) _controller?.pause();
  }

  @override
  void dispose() {
    final controller = _controller;
    controller?.removeListener(_onTick);
    controller?.dispose();
    final url = _url;
    if (url != null) _server.release(url);
    super.dispose();
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration) {
        controller.seekTo(Duration.zero);
      }
      controller.play();
    }
  }

  static String _format(Duration d) {
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(h > 0 ? 2 : 1, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;
    if (_failed || (controller?.value.hasError ?? false)) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FileIcon(
                item: widget.item,
                size: 56,
                color: BvColors.viewerMuted,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.fileOpenFailed,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15.5),
              ),
            ],
          ),
        ),
      );
    }
    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: BvColors.cyan),
      );
    }
    final value = controller.value;
    final isVideo = widget.item.isVideo && value.size.width > 0;
    const tabular = [FontFeature.tabularFigures()];

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _showControls = !_showControls),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isVideo)
            AspectRatio(
              aspectRatio: value.aspectRatio,
              child: VideoPlayer(controller),
            )
          else
            FileIcon(item: widget.item, size: 96, color: BvColors.viewerMuted),
          if (_showControls || !value.isPlaying)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: BvColors.viewerBar,
                padding: EdgeInsets.fromLTRB(
                  6,
                  6,
                  16,
                  6 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Row(
                  children: [
                    BvIconButton(
                      icon: value.isPlaying ? BvIcons.pause : BvIcons.play,
                      tooltip: value.isPlaying
                          ? l10n.mediaPause
                          : l10n.mediaPlay,
                      color: Colors.white,
                      onPressed: _togglePlay,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: VideoProgressIndicator(
                          controller,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          colors: const VideoProgressColors(
                            playedColor: BvColors.cyan,
                            bufferedColor: Color.fromRGBO(255, 255, 255, .4),
                            backgroundColor: Color.fromRGBO(255, 255, 255, .28),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${_format(value.position)} / ${_format(value.duration)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontFeatures: tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
