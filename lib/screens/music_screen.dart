import 'package:flutter/material.dart';
import '../data/seed_catalog.dart';
import '../models/media_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';

class MusicScreen extends StatefulWidget {
  final AppState state;
  final ApiService api;

  const MusicScreen({
    super.key,
    required this.state,
    required this.api,
  });

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<SongTrack> _results = [];
  bool _loading = false;
  bool _freeFullMode = false; // false = iTunes live search (30s previews), true = Archive.org Full CC MP3
  String _selectedMood = 'Trending';
  String _lastQuery = 'top hits';

  @override
  void initState() {
    super.initState();
    _runSearch('trending hits');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    setState(() {
      _loading = true;
      _lastQuery = query;
    });

    List<SongTrack> tracks;
    if (_freeFullMode) {
      tracks = await widget.api.searchFreeFullSongs(query, rows: 12);
      if (tracks.isEmpty) {
        tracks = SeedCatalog.featuredSongs;
      }
    } else {
      tracks = await widget.api.searchItunesSongs(query, limit: 25);
    }

    if (mounted) {
      setState(() {
        _results = tracks;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  ShaderMask(
                    shaderCallback: (b) => YoColors.brandGradient.createShader(b),
                    child: const Text(
                      'YO Music',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: YoColors.emerald.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: YoColors.emerald.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Text(
                      'OFFLINE READY',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: YoColors.emerald,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (val) => _runSearch(val.isEmpty ? 'trending' : val),
                decoration: InputDecoration(
                  hintText: _freeFullMode
                      ? 'Search free full-length CC MP3 songs…'
                      : 'Search any song, artist, movie soundtrack…',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: YoColors.textSecondary,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: YoColors.primary,
                    ),
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      _runSearch(
                        _searchCtrl.text.isEmpty
                            ? 'trending'
                            : _searchCtrl.text,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),

          // Mode switch: All Online (iTunes Previews) vs Free Full MP3 (Archive.org)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeChip(
                      label: 'All Songs (Previews)',
                      icon: Icons.public_rounded,
                      selected: !_freeFullMode,
                      onTap: () {
                        if (!_freeFullMode) return;
                        setState(() => _freeFullMode = false);
                        _runSearch(
                          _searchCtrl.text.isEmpty
                              ? _lastQuery
                              : _searchCtrl.text,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeChip(
                      label: 'Full Free MP3 (CC)',
                      icon: Icons.download_for_offline_rounded,
                      selected: _freeFullMode,
                      onTap: () {
                        if (_freeFullMode) return;
                        setState(() => _freeFullMode = true);
                        _runSearch(
                          _searchCtrl.text.isEmpty
                              ? 'electronic music'
                              : _searchCtrl.text,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Mood chips
          SliverToBoxAdapter(
            child: SizedBox(
              height: 50,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                scrollDirection: Axis.horizontal,
                itemCount: SeedCatalog.musicMoods.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final mood = SeedCatalog.musicMoods[i];
                  final selected = _selectedMood == mood;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedMood = mood;
                        _searchCtrl.text = mood == 'Trending' ? '' : mood;
                      });
                      _runSearch(
                        mood == 'Trending' ? 'popular hits' : '$mood music',
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: selected ? YoColors.brandGradient : null,
                        color: selected ? null : YoColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? Colors.transparent
                              : YoColors.border,
                        ),
                      ),
                      child: Text(
                        mood,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : YoColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Featured Full-Length Offline-Ready Beats
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  Text(
                    'Full-Length Free Downloads',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.bolt_rounded, color: YoColors.secondary, size: 19),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 158,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: SeedCatalog.featuredSongs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final track = SeedCatalog.featuredSongs[i];
                  final isCurrent = widget.state.currentSong?.id == track.id;
                  final isDl =
                      widget.state.downloads.isSongDownloaded(track.id);
                  return GestureDetector(
                    onTap: () => widget.state.playSong(
                      track,
                      newQueue: SeedCatalog.featuredSongs,
                    ),
                    child: Container(
                      width: 138,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: i.isEven
                              ? const [Color(0xFF281736), Color(0xFF151520)]
                              : const [Color(0xFF2D161E), Color(0xFF151520)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isCurrent
                              ? YoColors.primary
                              : YoColors.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  gradient: YoColors.brandGradient,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isCurrent && widget.state.isPlaying
                                      ? Icons.graphic_eq_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                ),
                              ),
                              const Spacer(),
                              if (isDl)
                                const Icon(
                                  Icons.offline_pin_rounded,
                                  color: YoColors.emerald,
                                  size: 20,
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            track.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${track.genre} • ${formatDuration(Duration(seconds: track.durationSeconds))}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: YoColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Search results header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _freeFullMode
                          ? 'Free CC MP3 Results'
                          : 'Online Song Results',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${_results.length} songs',
                    style: const TextStyle(
                      fontSize: 12,
                      color: YoColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_loading)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(42),
                child: Center(
                  child: CircularProgressIndicator(color: YoColors.primary),
                ),
              ),
            )
          else if (_results.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(36),
                child: Center(
                  child: Text(
                    'No songs found. Try another search or switch mode!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: YoColors.textSecondary),
                  ),
                ),
              ),
            )
          else
            SliverList.builder(
              itemCount: _results.length,
              itemBuilder: (_, i) {
                final track = _results[i];
                return _SongRow(
                  track: track,
                  state: widget.state,
                  queue: _results,
                );
              },
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? YoColors.primary.withValues(alpha: 0.16)
              : YoColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? YoColors.primary : YoColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? YoColors.primary : YoColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : YoColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SongRow extends StatelessWidget {
  final SongTrack track;
  final AppState state;
  final List<SongTrack> queue;

  const _SongRow({
    required this.track,
    required this.state,
    required this.queue,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrent = state.currentSong?.id == track.id;
    final isDl = state.downloads.isSongDownloaded(track.id);
    final isDling = state.downloads.isDownloading(track.id);
    final progress = state.downloads.progressFor(track.id);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () => state.playSong(track, newQueue: queue),
      leading: Stack(
        alignment: Alignment.center,
        children: [
          YoArtwork(url: track.artworkUrl, size: 52, radius: 12),
          if (isCurrent)
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                state.isPlaying
                    ? Icons.graphic_eq_rounded
                    : Icons.play_arrow_rounded,
                color: YoColors.primary,
              ),
            ),
        ],
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 14.5,
          color: isCurrent ? YoColors.primary : YoColors.textPrimary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Flexible(
              child: Text(
                track.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: YoColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: track.isPreview
                    ? YoColors.secondary.withValues(alpha: 0.16)
                    : YoColors.emerald.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                track.sourceLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: track.isPreview
                      ? YoColors.secondary
                      : YoColors.emerald,
                ),
              ),
            ),
          ],
        ),
      ),
      trailing: GestureDetector(
        onTap: () async {
          if (isDl) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Saved in Downloads for offline listening!'),
              ),
            );
            return;
          }
          if (isDling) {
            state.downloads.cancelDownload(track.id);
            return;
          }
          final ok = await state.downloads.downloadSong(track);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ok
                      ? 'Saved "${track.title}" to Downloads & Music/YO shorts!'
                      : 'Could not download this song.',
                ),
              ),
            );
          }
        },
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isDl
                ? YoColors.emerald.withValues(alpha: 0.16)
                : YoColors.surfaceElevated,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDl ? YoColors.emerald : YoColors.border,
            ),
          ),
          child: isDling
              ? Padding(
                  padding: const EdgeInsets.all(9),
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 2.5,
                    color: YoColors.primary,
                  ),
                )
              : Icon(
                  isDl
                      ? Icons.offline_pin_rounded
                      : Icons.download_rounded,
                  size: 20,
                  color: isDl ? YoColors.emerald : Colors.white,
                ),
        ),
      ),
    );
  }
}
