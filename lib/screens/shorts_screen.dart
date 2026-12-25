import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../data/seed_catalog.dart';
import '../models/media_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../theme.dart';

class ShortsScreen extends StatefulWidget {
  final AppState state;
  final ApiService api;
  final bool isVisible;

  const ShortsScreen({
    super.key,
    required this.state,
    required this.api,
    required this.isVisible,
  });

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  final PageController _pageController = PageController();
  int _activeIndex = 0;
  bool _isLoadingMore = false;
  int _archivePage = 1;
  String _lastCategory = 'All';

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _pageController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    final focus = widget.state.pendingFocusVideo;
    if (focus != null) {
      final list = widget.state.filteredShorts;
      final idx = list.indexWhere((e) => e.id == focus.id);
      widget.state.clearPendingFocusVideo();
      if (idx >= 0 && mounted) {
        setState(() => _activeIndex = idx);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients) {
            _pageController.jumpToPage(idx);
          }
        });
      }
      return;
    }

    if (_lastCategory != widget.state.selectedShortCategory) {
      _lastCategory = widget.state.selectedShortCategory;
      _activeIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  Future<void> _loadMoreFromArchive() async {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);
    final cat = widget.state.selectedShortCategory;
    final query = switch (cat) {
      'Action' => 'action OR chase OR sci-fi short',
      'Comedy' => 'comedy OR funny OR slapstick OR chaplin OR keaton',
      'Stunts' => 'stunt OR sports OR skateboard OR adventure',
      _ => 'comedy OR action OR animation short film',
    };
    final fetched = await widget.api.searchShorts(
      query: query,
      category: cat == 'All' ? 'Entertainment' : cat,
      rows: 8,
      page: _archivePage,
    );
    _archivePage++;
    widget.state.appendDiscoveredShorts(fetched);
    if (mounted) setState(() => _isLoadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    final videos = widget.state.filteredShorts;

    return Stack(
      children: [
        if (videos.isEmpty)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.movie_filter_rounded,
                  size: 56,
                  color: YoColors.textMuted,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No clips in this category yet',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _loadMoreFromArchive,
                  style: FilledButton.styleFrom(
                    backgroundColor: YoColors.primary,
                  ),
                  icon: const Icon(Icons.explore_rounded),
                  label: const Text('Load Free Clips'),
                ),
              ],
            ),
          )
        else
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: videos.length,
            onPageChanged: (idx) {
              setState(() => _activeIndex = idx);
              if (idx >= videos.length - 2) {
                _loadMoreFromArchive();
              }
            },
            itemBuilder: (_, idx) {
              return _ShortVideoTile(
                key: ValueKey(videos[idx].id),
                video: videos[idx],
                state: widget.state,
                shouldPlay: widget.isVisible && idx == _activeIndex,
              );
            },
          ),

        // Floating top bar with YO shorts branding & category pills
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: 30,
                        height: 30,
                      ),
                    ),
                    const SizedBox(width: 8),
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          YoColors.brandGradient.createShader(bounds),
                      child: const Text(
                        'YO shorts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (_isLoadingMore)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: YoColors.secondary,
                              ),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'More…',
                              style: TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: widget.state.toggleMute,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          widget.state.isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: SeedCatalog.shortCategories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final cat = SeedCatalog.shortCategories[i];
                      final selected =
                          widget.state.selectedShortCategory == cat;
                      return GestureDetector(
                        onTap: () {
                          widget.state.setShortCategory(cat);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient:
                                selected ? YoColors.brandGradient : null,
                            color: selected
                                ? null
                                : Colors.black.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? Colors.transparent
                                  : Colors.white24,
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShortVideoTile extends StatefulWidget {
  final ShortVideo video;
  final AppState state;
  final bool shouldPlay;

  const _ShortVideoTile({
    super.key,
    required this.video,
    required this.state,
    required this.shouldPlay,
  });

  @override
  State<_ShortVideoTile> createState() => _ShortVideoTileState();
}

class _ShortVideoTileState extends State<_ShortVideoTile> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _hasError = false;
  bool _userPaused = false;
  bool _showHeart = false;
  bool _showPauseIcon = false;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_syncVolume);
    _initController();
  }

  @override
  void didUpdateWidget(covariant _ShortVideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shouldPlay != widget.shouldPlay) {
      _syncPlayback();
    }
  }

  void _syncVolume() {
    _controller?.setVolume(widget.state.isMuted ? 0 : 1);
  }

  void _syncPlayback() {
    final c = _controller;
    if (c == null || !_initialized) return;
    if (widget.shouldPlay && !_userPaused) {
      widget.state.pauseAudioIfPlaying();
      c.play();
    } else {
      c.pause();
    }
  }

  Future<void> _initController() async {
    try {
      final local = widget.state.downloads.localVideo(widget.video.id);
      final VideoPlayerController c;
      if (local?.localPath != null && File(local!.localPath!).existsSync()) {
        c = VideoPlayerController.file(File(local.localPath!));
      } else {
        c = VideoPlayerController.networkUrl(
          Uri.parse(widget.video.videoUrl),
          httpHeaders: const {'User-Agent': 'YOShortsApp/1.0'},
        );
      }

      _controller = c;
      await c.initialize();
      if (!mounted) {
        c.dispose();
        return;
      }
      c.setLooping(true);
      c.setVolume(widget.state.isMuted ? 0 : 1);
      setState(() {
        _initialized = true;
        _hasError = false;
      });
      _syncPlayback();
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_syncVolume);
    _controller?.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!_initialized || _controller == null) return;
    setState(() {
      _userPaused = !_userPaused;
      _showPauseIcon = true;
    });
    if (_userPaused) {
      _controller!.pause();
    } else {
      widget.state.pauseAudioIfPlaying();
      _controller!.play();
    }
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _showPauseIcon = false);
    });
  }

  void _handleDoubleTap() {
    if (!widget.state.likedIds.contains(widget.video.id)) {
      widget.state.toggleLike(widget.video.id);
    }
    setState(() => _showHeart = true);
    Future.delayed(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final liked = widget.state.likedIds.contains(widget.video.id);
    final saved = widget.state.savedIds.contains(widget.video.id);
    final isDownloaded =
        widget.state.downloads.isVideoDownloaded(widget.video.id);
    final isDownloading = widget.state.downloads.isDownloading(widget.video.id);
    final dlProgress = widget.state.downloads.progressFor(widget.video.id);

    return GestureDetector(
      onTap: _handleTap,
      onDoubleTap: _handleDoubleTap,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video surface or fallback poster
            if (_initialized && _controller != null)
              FittedBox(
                fit: _controller!.value.aspectRatio > 1.0
                    ? BoxFit.contain
                    : BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              )
            else if (widget.video.thumbnailUrl.isNotEmpty)
              Image.network(
                widget.video.thumbnailUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _bgFallback(),
              )
            else
              _bgFallback(),

            // Ambient readability gradients
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x99000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xDD000000),
                  ],
                  stops: [0.0, 0.2, 0.55, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),

            // Buffering / error indicator
            if (!_initialized && !_hasError)
              const Center(
                child: CircularProgressIndicator(
                  color: YoColors.primary,
                  strokeWidth: 3,
                ),
              ),

            if (_hasError)
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 32),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.wifi_off_rounded,
                        size: 42,
                        color: YoColors.secondary,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Stream unavailable right now',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Swipe for the next clip or retry loading.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: YoColors.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          setState(() => _hasError = false);
                          _initController();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: YoColors.primary,
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),

            // Tap pause/play flash icon
            if (_showPauseIcon || _userPaused)
              Center(
                child: AnimatedOpacity(
                  opacity: (_showPauseIcon || _userPaused) ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _userPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
              ),

            // Double-tap heart animation
            if (_showHeart)
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1.2),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  builder: (_, val, child) =>
                      Transform.scale(scale: val, child: child),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: YoColors.primary,
                    size: 96,
                    shadows: [
                      Shadow(color: Colors.black54, blurRadius: 24),
                    ],
                  ),
                ),
              ),

            // Right-side vertical action buttons
            Positioned(
              right: 12,
              bottom: 42,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RailButton(
                    icon: liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: liked ? YoColors.primary : Colors.white,
                    label: formatCount(widget.video.likes + (liked ? 1 : 0)),
                    onTap: () => widget.state.toggleLike(widget.video.id),
                  ),
                  const SizedBox(height: 16),
                  _RailButton(
                    icon: saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? YoColors.secondary : Colors.white,
                    label: saved ? 'Saved' : 'Save',
                    onTap: () => widget.state.toggleSave(widget.video.id),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      if (isDownloaded) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Already downloaded — plays offline in Downloads!'),
                          ),
                        );
                        return;
                      }
                      if (isDownloading) {
                        widget.state.downloads.cancelDownload(widget.video.id);
                        return;
                      }
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Downloading "${widget.video.title}" (no watermark)…',
                          ),
                        ),
                      );
                      final ok = await widget.state.downloads
                          .downloadVideo(widget.video);
                      if (mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Saved to Downloads & Movies/YO shorts!'
                                  : 'Download failed — please try again.',
                            ),
                          ),
                        );
                      }
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isDownloaded
                                ? YoColors.emerald.withValues(alpha: 0.25)
                                : Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDownloaded
                                  ? YoColors.emerald
                                  : Colors.white30,
                              width: 1.4,
                            ),
                          ),
                          child: isDownloading
                              ? Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircularProgressIndicator(
                                      value: dlProgress,
                                      strokeWidth: 3,
                                      color: YoColors.secondary,
                                    ),
                                    Text(
                                      '${(dlProgress * 100).round()}%',
                                      style: const TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                )
                              : Icon(
                                  isDownloaded
                                      ? Icons.offline_pin_rounded
                                      : Icons.download_rounded,
                                  color: isDownloaded
                                      ? YoColors.emerald
                                      : Colors.white,
                                  size: 25,
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isDownloaded
                              ? 'Offline'
                              : (widget.video.approxBytes > 0
                                  ? formatBytes(widget.video.approxBytes)
                                  : 'Save MP4'),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            shadows: [Shadow(blurRadius: 6)],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _RailButton(
                    icon: Icons.share_rounded,
                    color: Colors.white,
                    label: 'Share',
                    onTap: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              'Watch "${widget.video.title}" on YO shorts (${widget.video.videoUrl})',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Bottom-left metadata overlay
            Positioned(
              left: 14,
              right: 78,
              bottom: 26,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: YoColors.brandGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.video.category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          isDownloaded ? 'OFFLINE READY' : widget.video.license,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: isDownloaded
                                ? YoColors.emerald
                                : YoColors.cyan,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.video.creator,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.video.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Colors.white70,
                      height: 1.3,
                      shadows: [Shadow(blurRadius: 6)],
                    ),
                  ),
                ],
              ),
            ),

            // Progress bar at very bottom
            if (_initialized && _controller != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: VideoProgressIndicator(
                  _controller!,
                  allowScrubbing: true,
                  padding: EdgeInsets.zero,
                  colors: const VideoProgressColors(
                    playedColor: YoColors.primary,
                    bufferedColor: Colors.white30,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bgFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A1024), Color(0xFF09090D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.play_circle_fill_rounded,
          size: 72,
          color: YoColors.primary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _RailButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.42),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              shadows: [Shadow(blurRadius: 6)],
            ),
          ),
        ],
      ),
    );
  }
}
