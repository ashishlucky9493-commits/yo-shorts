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
  // 0 = Full Songs (Audius 2-6+ min), 1 = Free CC MP3 (Archive.org), 2 = Chart Previews (iTunes 30s)
  int _sourceMode = 0;
  String _selectedMood = 'Trending';
  String _lastQuery = 'trending';

  @override
  void initState() {
    super.initState();
    _runSearch('trending');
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
    if (_sourceMode == 0) {
      tracks = await widget.api.searchAudiusFullSongs(query, limit: 25);
      if (tracks.isEmpty) {
        tracks = await widget.api.searchFreeFullSongs(query, rows: 10);
      }
      if (tracks.isEmpty) {
        tracks = SeedCatalog.featuredSongs;
      }
    } else if (_sourceMode == 1) {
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
                      'FULL SONGS',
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
                onSubmitted: (val) =>
                    _runSearch(val.isEmpty ? 'trending' : val),
                decoration: InputDecoration(
                  hintText: _sourceMode == 0
                      ? 'Search full songs (Bollywood, Action, Pop, Rap)…'
                      : (_sourceMode == 1
                          ? 'Search free downloadable CC MP3 songs…'
                          : 'Search commercial chart hits (30s preview)…'),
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

          // Source mode selector: Full Songs / Free MP3 / 30s Chart Previews
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeChip(
                      label: 'Full Songs',
                      icon: Icons.music_note_rounded,
                      selected: _sourceMode == 0,
                      onTap: () {
                        if (_sourceMode == 0) return;
                        setState(() => _sourceMode = 0);
                        _runSearch(
                          _searchCtrl.text.isEmpty
                              ? _lastQuery
                              : _searchCtrl.text,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeChip(
                      label: 'Free MP3',
                      icon: Icons.download_for_offline_rounded,
                      selected: _sourceMode == 1,
                      onTap: () {
                        if (_sourceMode == 1) return;
                        setState(() => _sourceMode = 1);
                        _runSearch(
                          _searchCtrl.text.isEmpty
                              ? 'electronic music'
                              : _searchCtrl.text,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ModeChip(
                      label: '30s Hits',
                      icon: Icons.public_rounded,
                      selected: _sourceMode == 2,
                      onTap: () {
                        if (_sourceMode == 2) return;
                        setState(() => _sourceMode = 2);
                        _runSearch(
                          _searchCtrl.text.isEmpty
                              ? 'top hits'
                              : _searchCtrl.text,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Small helpful note for commercial hits
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _sourceMode == 0
                    ? 'Full-length (2–6+ min) songs via Audius open catalog. Download button is enabled whenever the artist allows offline saving.'
                    : (_sourceMode == 1
                        ? 'Full-length public-domain & Creative Commons MP3 songs ready for offline download.'
                        : 'Commercial chart songs from Apple iTunes are legally limited to 30-second previews.'),
                style: const TextStyle(
                  fontSize: 11.2,
                  color: YoColors.textSecondary,
                  height: 1.3,
                ),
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
                separatorBuilder: (_, _) => const SizedBox(width: 8),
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
                        mood == 'Trending' ? 'trending' : mood,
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
                    'Full-Length Offline Downloads',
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
                separatorBuilder: (_, _) => const SizedBox(width: 12),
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
                      width: 142,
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
                              color: YoColors.emerald,
                              fontWeight: FontWeight.w700,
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
                      _sourceMode == 0
                          ? 'Full-Length Song Results'
                          : (_sourceMode == 1
                              ? 'Free CC MP3 Results'
                              : 'Chart Previews (30s)'),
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
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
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
              size: 14,
              color: selected ? YoColors.primary : YoColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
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
                    : (track.canDownload
                        ? YoColors.emerald.withValues(alpha: 0.16)
                        : YoColors.violet.withValues(alpha: 0.18)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                track.sourceLabel,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: track.isPreview
                      ? YoColors.secondary
                      : (track.canDownload
                          ? YoColors.emerald
                          : YoColors.cyan),
                ),
              ),
            ),
          ],
        ),
      ),
      trailing: track.canDownload
          ? GestureDetector(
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
            )
          : Tooltip(
              message: 'Stream only — artist disabled offline download',
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: YoColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: YoColors.border),
                ),
                child: const Icon(
                  Icons.headphones_rounded,
                  size: 18,
                  color: YoColors.textMuted,
                ),
              ),
            ),
    );
  }
}
