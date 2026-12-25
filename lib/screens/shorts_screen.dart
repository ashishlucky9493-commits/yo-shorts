import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../data/seed_catalog.dart';
import '../models/media_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/subtitle_service.dart';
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
  final TextEditingController _searchCtrl = TextEditingController();
  final SubtitleService _subtitleService = SubtitleService();

  int _activeIndex = 0;
  bool _isLoadingMore = false;
  bool _searchOpen = false;
  bool _isSearching = false;
  String _searchQuery = '';
  List<ShortVideo> _searchResults = [];
  late int _archivePage;
  String _lastCategory = 'All';
  String _lastLanguage = 'All';

  @override
  void initState() {
    super.initState();
    _archivePage = 1 + Random().nextInt(3); // Fresh random clips every launch!
    _lastLanguage = widget.state.selectedLanguage;
    widget.state.addListener(_onStateChanged);
    // Warm up fresh clips in the background right on app open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMoreFromArchive(silent: true);
    });
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _pageController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    final focus = widget.state.pendingFocusVideo;
    if (focus != null) {
      if (_searchOpen || _searchQuery.isNotEmpty) {
        setState(() {
          _searchOpen = false;
          _searchQuery = '';
          _searchResults = [];
          _searchCtrl.clear();
        });
      }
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

    if (_lastCategory != widget.state.selectedShortCategory ||
        _lastLanguage != widget.state.selectedLanguage) {
      final langChanged = _lastLanguage != widget.state.selectedLanguage;
      _lastCategory = widget.state.selectedShortCategory;
      _lastLanguage = widget.state.selectedLanguage;
      _activeIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      if (langChanged) {
        _archivePage = 1 + Random().nextInt(2);
        _loadMoreFromArchive();
      }
    }
  }

  Future<void> _shuffleFreshFeed() async {
    _archivePage = 1 + Random().nextInt(5);
    widget.state.reshuffleFeed();
    setState(() => _activeIndex = 0);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Loaded a fresh mix of Shorts!'),
        duration: Duration(seconds: 2),
      ),
    );
    await _loadMoreFromArchive();
  }

  Future<void> _runShortsSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _searchQuery = '';
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }
    setState(() {
      _searchQuery = q;
      _isSearching = true;
    });

    final lower = q.toLowerCase();
    final localMatches = widget.state.allShorts
        .where((v) =>
            v.title.toLowerCase().contains(lower) ||
            v.description.toLowerCase().contains(lower) ||
            v.category.toLowerCase().contains(lower) ||
            v.language.toLowerCase().contains(lower))
        .toList();

    final remoteMatches = await widget.api.searchShorts(
      query: q,
      category: 'Action',
      language: widget.state.selectedLanguage,
      rows: 10,
      page: 1,
    );

    final seen = <String>{};
    final merged = <ShortVideo>[];
    for (final v in [...localMatches, ...remoteMatches]) {
      if (seen.add(v.id)) merged.add(v);
    }

    if (mounted) {
      setState(() {
        _searchResults = merged;
        _isSearching = false;
        _activeIndex = 0;
      });
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  Future<void> _loadMoreFromArchive({bool silent = false}) async {
    if (_isLoadingMore || _searchQuery.isNotEmpty) return;
    if (!silent) setState(() => _isLoadingMore = true);
    final cat = widget.state.selectedShortCategory;
    final lang = widget.state.selectedLanguage;
    final query = switch (cat) {
      'Action' => 'action OR chase OR sci-fi short',
      'Fighting' => '"martial arts" OR "fight" OR "superhero" OR sword fight',
      'Comedy' => 'comedy OR funny OR slapstick OR chaplin OR keaton',
      'Stunts' => 'stunt OR sports OR skateboard OR adventure',
      _ => 'comedy OR action OR fighting OR animation short film',
    };
    final fetched = await widget.api.searchShorts(
      query: query,
      category: cat == 'All' ? 'Entertainment' : cat,
      language: lang,
      rows: 8,
      page: _archivePage,
    );
    _archivePage++;
    fetched.shuffle(Random());
    widget.state.appendDiscoveredShorts(fetched);
    if (mounted && !silent) setState(() => _isLoadingMore = false);
  }

  void _showLanguageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: YoColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Video Language',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'Loads fresh clips matching your chosen language from the open catalog.',
              style: TextStyle(fontSize: 12, color: YoColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SeedCatalog.videoLanguages.map((lang) {
                final selected = widget.state.selectedLanguage == lang;
                return ChoiceChip(
                  label: Text(
                    lang,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  selected: selected,
                  selectedColor: YoColors.primary,
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    widget.state.setSelectedLanguage(lang);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videos = _searchQuery.isNotEmpty
        ? _searchResults
        : widget.state.filteredShorts;

    return Stack(
      children: [
        if (_isSearching)
          const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: YoColors.primary),
                SizedBox(height: 12),
                Text(
                  'Searching Shorts…',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          )
        else if (videos.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.movie_filter_rounded,
                    size: 56,
                    color: YoColors.textMuted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'No free clips found for "$_searchQuery"'
                        : 'Loading fresh ${widget.state.selectedLanguage} clips…',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _searchQuery.isNotEmpty
                        ? () {
                            _searchCtrl.clear();
                            _runShortsSearch('');
                          }
                        : _loadMoreFromArchive,
                    style: FilledButton.styleFrom(
                      backgroundColor: YoColors.primary,
                    ),
                    icon: Icon(
                      _searchQuery.isNotEmpty
                          ? Icons.clear_rounded
                          : Icons.refresh_rounded,
                    ),
                    label: Text(
                      _searchQuery.isNotEmpty
                          ? 'Back to Feed'
                          : 'Load Clips',
                    ),
                  ),
                ],
              ),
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
                key: ValueKey(
                    '${videos[idx].id}_${widget.state.preferredQuality}_${widget.state.shuffleEpoch}'),
                video: videos[idx],
                state: widget.state,
                subtitleService: _subtitleService,
                shouldPlay: widget.isVisible && idx == _activeIndex,
              );
            },
          ),

        // Floating top bar with brand, Language, Shuffle, Search, Mute & categories
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_searchOpen)
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: YoColors.primary, width: 1.4),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _searchOpen = false;
                              _searchCtrl.clear();
                              _searchQuery = '';
                              _searchResults = [];
                            });
                          },
                        ),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            autofocus: true,
                            textInputAction: TextInputAction.search,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                            ),
                            decoration: const InputDecoration(
                              hintText: 'Search fighting, hindi, telugu, comedy…',
                              hintStyle: TextStyle(color: Colors.white54),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                            onSubmitted: _runShortsSearch,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.search_rounded,
                            color: YoColors.primary,
                            size: 21,
                          ),
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                            _runShortsSearch(_searchCtrl.text);
                          },
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.asset(
                          'assets/images/app_icon.png',
                          width: 28,
                          height: 28,
                        ),
                      ),
                      const SizedBox(width: 7),
                      ShaderMask(
                        shaderCallback: (bounds) =>
                            YoColors.brandGradient.createShader(bounds),
                        child: const Text(
                          'YO shorts',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      // Language picker pill
                      GestureDetector(
                        onTap: _showLanguageSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: widget.state.selectedLanguage != 'All'
                                  ? YoColors.secondary
                                  : Colors.white24,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.translate_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.state.selectedLanguage == 'All'
                                    ? 'Lang'
                                    : widget.state.selectedLanguage,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _TopIconBtn(
                        icon: Icons.shuffle_rounded,
                        onTap: _shuffleFreshFeed,
                      ),
                      const SizedBox(width: 6),
                      _TopIconBtn(
                        icon: Icons.search_rounded,
                        onTap: () => setState(() => _searchOpen = true),
                      ),
                      const SizedBox(width: 6),
                      _TopIconBtn(
                        icon: widget.state.isMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        onTap: widget.state.toggleMute,
                      ),
                    ],
                  ),
                const SizedBox(height: 9),
                if (_searchQuery.isEmpty)
                  SizedBox(
                    height: 32,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: SeedCatalog.shortCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 7),
                      itemBuilder: (_, i) {
                        final cat = SeedCatalog.shortCategories[i];
                        final selected =
                            widget.state.selectedShortCategory == cat;
                        return GestureDetector(
                          onTap: () => widget.state.setShortCategory(cat),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient:
                                  selected ? YoColors.brandGradient : null,
                              color: selected
                                  ? null
                                  : Colors.black.withValues(alpha: 0.48),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selected
                                    ? Colors.transparent
                                    : Colors.white24,
                              ),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                fontSize: 12,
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
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: YoColors.primary.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Showing ${videos.length} result(s) for "$_searchQuery"',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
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

class _TopIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(7.5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.52),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

class _ShortVideoTile extends StatefulWidget {
  final ShortVideo video;
  final AppState state;
  final SubtitleService subtitleService;
  final bool shouldPlay;

  const _ShortVideoTile({
    super.key,
    required this.video,
    required this.state,
    required this.subtitleService,
    required this.shouldPlay,
  });

  @override
  State<_ShortVideoTile> createState() => _ShortVideoTileState();
}

class _ShortVideoTileState extends State<_ShortVideoTile> {
  VideoPlayerController? _controller;
  late VideoQualityOption _activeQuality;
  bool _initialized = false;
  bool _hasError = false;
  bool _userPaused = false;
  bool _showHeart = false;
  bool _showPauseIcon = false;
  bool _fillScreen = true; // True full-screen edge-to-edge 9:16 fill like YouTube Shorts!

  List<SubtitleCue> _cues = const [];
  String? _activeCaption;

  @override
  void initState() {
    super.initState();
    _activeQuality = widget.video.pickQuality(widget.state.preferredQuality);
    widget.state.addListener(_syncState);
    _initController();
    _loadCaptions();
  }

  Future<void> _loadCaptions() async {
    if (widget.video.subtitleUrl.isNotEmpty) {
      final loaded =
          await widget.subtitleService.loadSubtitles(widget.video.subtitleUrl);
      if (mounted) setState(() => _cues = loaded);
    }
  }

  @override
  void didUpdateWidget(covariant _ShortVideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shouldPlay != widget.shouldPlay) {
      _syncPlayback();
    }
  }

  void _syncState() {
    _controller?.setVolume(widget.state.isMuted ? 0 : 1);
    if (mounted) setState(() {});
  }

  void _onVideoTick() {
    final c = _controller;
    if (c == null || !mounted || !widget.state.subtitlesEnabled) {
      if (_activeCaption != null && mounted) {
        setState(() => _activeCaption = null);
      }
      return;
    }
    if (_cues.isEmpty) return;
    final cap = SubtitleService.activeCaption(_cues, c.value.position);
    if (cap != _activeCaption) {
      setState(() => _activeCaption = cap);
    }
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

  Future<void> _initController({Duration? seekTo}) async {
    final old = _controller;
    old?.removeListener(_onVideoTick);
    try {
      final local = widget.state.downloads.localVideo(widget.video.id);
      final VideoPlayerController c;
      if (local?.localPath != null && File(local!.localPath!).existsSync()) {
        c = VideoPlayerController.file(File(local.localPath!));
      } else {
        c = VideoPlayerController.networkUrl(
          Uri.parse(_activeQuality.url),
          httpHeaders: const {'User-Agent': 'YOShortsApp/1.2'},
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
      c.addListener(_onVideoTick);
      if (seekTo != null && seekTo < c.value.duration) {
        await c.seekTo(seekTo);
      }
      old?.dispose();
      setState(() {
        _initialized = true;
        _hasError = false;
      });
      _syncPlayback();
    } catch (_) {
      old?.dispose();
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  Future<void> _switchQuality(VideoQualityOption option) async {
    final currentPos = _controller?.value.position;
    setState(() {
      _activeQuality = option;
      _initialized = false;
      _hasError = false;
    });
    await _initController(seekTo: currentPos);
  }

  void _showQualitySheet() {
    final options = widget.video.availableQualities;
    showModalBottomSheet(
      context: context,
      backgroundColor: YoColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Video Quality',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Default: ${widget.state.preferredQuality} • Up to ${widget.video.maxQualityLabel} for this clip',
              style: const TextStyle(
                fontSize: 12,
                color: YoColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ...options.map((q) {
              final selected = _activeQuality.url == q.url;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(
                  q.height >= 1080
                      ? Icons.hd_rounded
                      : (q.height >= 720
                          ? Icons.high_quality_rounded
                          : Icons.sd_rounded),
                  color: selected ? YoColors.primary : Colors.white70,
                ),
                title: Text(
                  '${q.label}${q.height >= 1080 ? ' Full HD' : (q.height >= 720 ? ' HD' : ' Data Saver')}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? YoColors.primary : Colors.white,
                  ),
                ),
                subtitle: Text(
                  q.approxBytes > 0
                      ? formatBytes(q.approxBytes)
                      : 'Adaptive stream',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: selected
                    ? const Icon(Icons.check_circle_rounded,
                        color: YoColors.primary)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  _switchQuality(q);
                },
              );
            }),
            const Divider(color: YoColors.border, height: 22),
            const Text(
              'Default Quality for All Videos',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: YoColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: SeedCatalog.videoQualityPresets.map((preset) {
                final isDef = widget.state.preferredQuality == preset;
                return ChoiceChip(
                  label: Text(preset),
                  selected: isDef,
                  selectedColor: YoColors.primary,
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    widget.state.setPreferredQuality(preset);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  void _startDownloadWithQuality() {
    final options = widget.video.availableQualities;
    if (options.length <= 1) {
      _performDownload(_activeQuality);
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: YoColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose Download Quality (No Watermark)',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            ...options.map(
              (q) => ListTile(
                leading: const Icon(
                  Icons.download_rounded,
                  color: YoColors.secondary,
                ),
                title: Text(
                  '${q.label} MP4',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  q.approxBytes > 0 ? formatBytes(q.approxBytes) : 'Direct MP4',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _performDownload(q);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _performDownload(VideoQualityOption quality) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Downloading "${widget.video.title}" in ${quality.label} (no watermark)…',
        ),
      ),
    );
    final ok = await widget.state.downloads.downloadVideo(
      widget.video,
      quality: quality,
    );
    if (mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Saved ${quality.label} MP4 to Downloads & Movies/YO shorts!'
                : 'Download failed — please try again.',
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.state.removeListener(_syncState);
    _controller?.removeListener(_onVideoTick);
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
    final ccOn = widget.state.subtitlesEnabled;

    return GestureDetector(
      onTap: _handleTap,
      onDoubleTap: _handleDoubleTap,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // TRUE full-bleed edge-to-edge fill like YouTube Shorts (zero black bars!)
            if (_initialized && _controller != null)
              Positioned.fill(
                child: ClipRect(
                  child: FittedBox(
                    fit: _fillScreen ? BoxFit.cover : BoxFit.contain,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: _controller!.value.size.width > 0
                          ? _controller!.value.size.width
                          : 1080,
                      height: _controller!.value.size.height > 0
                          ? _controller!.value.size.height
                          : 1920,
                      child: VideoPlayer(_controller!),
                    ),
                  ),
                ),
              )
            else if (widget.video.thumbnailUrl.isNotEmpty)
              Positioned.fill(
                child: Image.network(
                  widget.video.thumbnailUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _bgFallback(),
                ),
              )
            else
              _bgFallback(),

            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0x99000000),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xE0000000),
                  ],
                  stops: [0.0, 0.22, 0.56, 1.0],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),

            if (!_initialized && !_hasError)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: YoColors.primary,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Loading ${_activeQuality.label}…',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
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
                    shadows: [Shadow(color: Colors.black54, blurRadius: 24)],
                  ),
                ),
              ),

            // Live synced Subtitles (CC) overlay pill
            if (ccOn && _activeCaption != null && _activeCaption!.isNotEmpty)
              Positioned(
                left: 20,
                right: 78,
                bottom: 152,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      _activeCaption!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                  ),
                ),
              ),

            // Right-side action rail (CC, Quality, 9:16/Fit, Like, Save, Download, Share)
            Positioned(
              right: 10,
              bottom: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Subtitles toggle button
                  _RailButton(
                    icon: ccOn
                        ? Icons.closed_caption_rounded
                        : Icons.closed_caption_off_rounded,
                    color: ccOn ? YoColors.emerald : Colors.white70,
                    label: ccOn
                        ? (_cues.isNotEmpty ? 'CC ON' : 'CC')
                        : 'CC OFF',
                    onTap: () async {
                      await widget.state.toggleSubtitles();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              widget.state.subtitlesEnabled
                                  ? (_cues.isNotEmpty
                                      ? 'Subtitles enabled!'
                                      : 'Subtitles enabled (no CC file attached to this clip)')
                                  : 'Subtitles turned off',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 11),
                  _RailButton(
                    icon: Icons.tune_rounded,
                    color: YoColors.cyan,
                    label: isDownloaded ? 'Offline' : _activeQuality.label,
                    onTap: _showQualitySheet,
                  ),
                  const SizedBox(height: 11),
                  _RailButton(
                    icon: _fillScreen
                        ? Icons.crop_portrait_rounded
                        : Icons.fit_screen_rounded,
                    color: Colors.white,
                    label: _fillScreen ? '9:16' : 'Fit',
                    onTap: () => setState(() => _fillScreen = !_fillScreen),
                  ),
                  const SizedBox(height: 11),
                  _RailButton(
                    icon: liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: liked ? YoColors.primary : Colors.white,
                    label: formatCount(widget.video.likes + (liked ? 1 : 0)),
                    onTap: () => widget.state.toggleLike(widget.video.id),
                  ),
                  const SizedBox(height: 11),
                  _RailButton(
                    icon: saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? YoColors.secondary : Colors.white,
                    label: saved ? 'Saved' : 'Save',
                    onTap: () => widget.state.toggleSave(widget.video.id),
                  ),
                  const SizedBox(height: 11),
                  GestureDetector(
                    onTap: () {
                      if (isDownloaded) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Already downloaded — plays offline in Downloads!',
                            ),
                          ),
                        );
                        return;
                      }
                      if (isDownloading) {
                        widget.state.downloads.cancelDownload(widget.video.id);
                        return;
                      }
                      _startDownloadWithQuality();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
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
                                        fontSize: 9,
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
                                  size: 22,
                                ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isDownloaded ? 'Offline' : 'Save',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            shadows: [Shadow(blurRadius: 6)],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 11),
                  _RailButton(
                    icon: Icons.share_rounded,
                    color: Colors.white,
                    label: 'Share',
                    onTap: () {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              'Watch "${widget.video.title}" on YO shorts (${_activeQuality.url})',
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Bottom-left metadata
            Positioned(
              left: 14,
              right: 76,
              bottom: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          gradient: YoColors.brandGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.video.category.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          isDownloaded
                              ? 'OFFLINE READY'
                              : '${widget.video.language} • ${_activeQuality.label}',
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
                  const SizedBox(height: 7),
                  Text(
                    widget.video.creator,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.video.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      height: 1.25,
                      shadows: [Shadow(blurRadius: 6)],
                    ),
                  ),
                ],
              ),
            ),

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
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.44),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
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
