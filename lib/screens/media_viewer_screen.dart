import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';

class MediaViewerScreen extends StatefulWidget {
  const MediaViewerScreen({super.key, required this.items, required this.initialIndex, required this.storage});

  final List<Attachment> items;
  final int initialIndex;
  final FileStorage storage;

  @override
  State<MediaViewerScreen> createState() => _MediaViewerScreenState();
}

class _MediaViewerScreenState extends State<MediaViewerScreen> {
  late final PageController _pageController = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black38,
        foregroundColor: Colors.white,
        title: Text(s.digits('${_index + 1} / ${widget.items.length}')),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.items.length,
        onPageChanged: (index) => setState(() => _index = index),
        itemBuilder: (context, index) {
          final item = widget.items[index];
          final file = widget.storage.resolve(item.relPath);
          if (item.isVideo) return _VideoPage(file: file);
          return InteractiveViewer(
            maxScale: 5,
            child: Center(
              child: Image.file(
                file,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VideoPage extends StatefulWidget {
  const _VideoPage({required this.file});

  final File file;

  @override
  State<_VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<_VideoPage> {
  late final VideoPlayerController _controller = VideoPlayerController.file(widget.file);
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback(VideoPlayerValue value) async {
    if (value.isPlaying) {
      await _controller.pause();
      return;
    }
    if (value.position >= value.duration) await _controller.seekTo(Duration.zero);
    await _controller.play();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(child: Icon(Icons.error_outline, color: Colors.white54, size: 48));
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        if (!value.isInitialized) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _togglePlayback(value),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                AspectRatio(aspectRatio: value.aspectRatio, child: VideoPlayer(_controller)),
                if (!value.isPlaying)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 48),
                  ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 24,
                  child: VideoProgressIndicator(_controller, allowScrubbing: true),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
