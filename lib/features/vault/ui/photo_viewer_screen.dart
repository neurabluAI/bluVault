import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_colors.dart';
import '../../../design/widgets/bv_nav_bar.dart';

import '../data/file_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/file_actions_menu.dart';
import 'widgets/file_content.dart';

/// Full-screen photo viewer: swipe left and right through all photos in
/// the order of the photo grid.
///
/// Only the visible photo and its direct neighbours are decrypted (so
/// swiping feels instant); photos further away are dropped from memory.
/// While a photo is zoomed in, swiping is paused so panning works.
class PhotoViewerScreen extends StatefulWidget {
  /// Creates the viewer, starting at the photo with [initialId].
  const PhotoViewerScreen({super.key, required this.initialId, this.folderId});

  /// Id of the photo to show first.
  final String initialId;

  /// Folder whose photos are swiped through (`null` = top level).
  final String? folderId;

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late String _currentId = widget.initialId;
  late final PageController _pages;
  int _lastIndex = 0;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    final photos = context.read<VaultCubit>().state.photosIn(widget.folderId);
    _lastIndex = photos.indexWhere((p) => p.id == widget.initialId);
    if (_lastIndex < 0) _lastIndex = 0;
    _pages = PageController(initialPage: _lastIndex);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Keeps showing the same photo when the list changes underneath (a new
  /// upload, a rename), and moves to a neighbour when it was removed.
  int _resolveIndex(List<FileItem> photos) {
    final index = photos.indexWhere((p) => p.id == _currentId);
    if (index >= 0) {
      if (index != _lastIndex) {
        _lastIndex = index;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pages.hasClients && _pages.page?.round() != index) {
            _pages.jumpToPage(index);
          }
        });
      }
      return index;
    }
    final fallback = _lastIndex.clamp(0, photos.length - 1);
    _currentId = photos[fallback].id;
    _lastIndex = fallback;
    _zoomed = false;
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final photos = context.select(
      (VaultCubit c) => c.state.photosIn(widget.folderId),
    );
    if (photos.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }
    final index = _resolveIndex(photos);
    final current = photos[index];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BvColors.viewerBg,
        appBar: BvNavBar(
          centerTitle: true,
          background: BvColors.viewerBar,
          foreground: Colors.white,
          titleWidget: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${index + 1} / ${photos.length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                current.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: BvColors.viewerMuted,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          actions: [
            FileActionsMenu(
              item: current,
              closeWhenRemoved: photos.length == 1,
              color: Colors.white,
            ),
          ],
        ),
        body: PageView.builder(
          controller: _pages,
          // Keeps one page on each side built, so neighbours are
          // decrypted ahead of time.
          allowImplicitScrolling: true,
          physics: _zoomed
              ? const NeverScrollableScrollPhysics()
              : const PageScrollPhysics(),
          itemCount: photos.length,
          onPageChanged: (i) => setState(() {
            _currentId = photos[i].id;
            _lastIndex = i;
            _zoomed = false;
          }),
          itemBuilder: (context, i) {
            final photo = photos[i];
            return FileContent(
              key: ValueKey(photo.id),
              item: photo,
              onDark: true,
              // Videos pause when swiped away.
              active: photo.id == _currentId,
              onZoomChanged: (zoomed) {
                if (photo.id == _currentId) {
                  setState(() => _zoomed = zoomed);
                }
              },
            );
          },
        ),
      ),
    );
  }
}
