import 'package:flutter/material.dart';
import '../models/media_models.dart';
import '../services/app_state.dart';
import '../theme.dart';

class YoArtwork extends StatelessWidget {
  final String url;
  final double size;
  final double radius;

  const YoArtwork({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isNotEmpty
          ? Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _placeholder(),
            )
          : _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(gradient: YoColors.brandGradient),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white,
        size: size * 0.48,
      ),
    );
  }
}

class MiniPlayerBar extends StatelessWidget {
  final AppState state;

  const MiniPlayerBar({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final song = state.currentSong;
    if (song == null) return const SizedBox.shrink();

    final maxMs = state.audioDuration.inMilliseconds.clamp(1, 1 << 31);
    final posMs = state.audioPosition.inMilliseconds.clamp(0, maxMs);
    final progress = posMs / maxMs;

    return GestureDetector(
      onTap: () => showNowPlayingSheet(context, state),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A26),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: YoColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    YoArtwork(url: song.artworkUrl, size: 42, radius: 10),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: YoColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              if (state.downloads.isSongDownloaded(song.id)) ...[
                                const Icon(
                                  Icons.offline_pin_rounded,
                                  size: 13,
                                  color: YoColors.emerald,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  '${song.artist} • ${song.sourceLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: YoColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: state.isAudioLoading
                          ? null
                          : state.togglePlayPause,
                      icon: state.isAudioLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: YoColors.primary,
                              ),
                            )
                          : Icon(
                              state.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 30,
                              color: Colors.white,
                            ),
                    ),
                    IconButton(
                      onPressed: state.playNext,
                      icon: const Icon(
                        Icons.skip_next_rounded,
                        size: 26,
                        color: YoColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(
                value: progress.isNaN ? 0 : progress,
                minHeight: 2.5,
                backgroundColor: YoColors.border,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(YoColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showNowPlayingSheet(BuildContext context, AppState state) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ListenableBuilder(
      listenable: Listenable.merge([state, state.downloads]),
      builder: (_, __) {
        final SongTrack? song = state.currentSong;
        if (song == null) return const SizedBox.shrink();

        final totalSec = state.audioDuration.inMilliseconds > 0
            ? state.audioDuration.inMilliseconds.toDouble()
            : (song.durationSeconds * 1000).clamp(1, 1 << 30).toDouble();
        final posSec = state.audioPosition.inMilliseconds
            .toDouble()
            .clamp(0.0, totalSec);

        final isDownloaded = state.downloads.isSongDownloaded(song.id);
        final isDownloading = state.downloads.isDownloading(song.id);
        final dlProgress = state.downloads.progressFor(song.id);

        return Container(
          height: MediaQuery.of(ctx).size.height * 0.88,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF231325), Color(0xFF0E0E16), YoColors.bg],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 4.5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                  ),
                  Column(
                    children: [
                      const Text(
                        'NOW PLAYING',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.8,
                          fontWeight: FontWeight.w700,
                          color: YoColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDownloaded ? 'Offline Mode Ready' : song.sourceLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDownloaded
                              ? YoColors.emerald
                              : YoColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () {
                      state.stopAudio();
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: YoColors.primary.withValues(alpha: 0.35),
                      blurRadius: 36,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: YoArtwork(
                  url: song.artworkUrl,
                  size: MediaQuery.of(ctx).size.width * 0.68,
                  radius: 28,
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${song.artist} • ${song.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: YoColors.textSecondary,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () async {
                      if (!song.canDownload) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'This artist enabled full streaming only — offline download is disabled.',
                            ),
                          ),
                        );
                        return;
                      }
                      if (isDownloaded) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('Saved in Downloads for offline listening!'),
                          ),
                        );
                        return;
                      }
                      if (isDownloading) {
                        state.downloads.cancelDownload(song.id);
                        return;
                      }
                      final ok = await state.downloads.downloadSong(song);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                              ok
                                  ? 'Downloaded "${song.title}" for offline listening!'
                                  : 'Download failed — please check connection.',
                            ),
                          ),
                        );
                      }
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isDownloaded
                            ? YoColors.emerald.withValues(alpha: 0.16)
                            : YoColors.surfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDownloaded
                              ? YoColors.emerald
                              : YoColors.border,
                        ),
                      ),
                      child: isDownloading
                          ? Padding(
                              padding: const EdgeInsets.all(10),
                              child: CircularProgressIndicator(
                                value: dlProgress,
                                strokeWidth: 3,
                                color: YoColors.primary,
                              ),
                            )
                          : Icon(
                              isDownloaded
                                  ? Icons.offline_pin_rounded
                                  : Icons.download_rounded,
                              color: isDownloaded
                                  ? YoColors.emerald
                                  : Colors.white,
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SliderTheme(
                data: SliderTheme.of(ctx).copyWith(
                  activeTrackColor: YoColors.primary,
                  inactiveTrackColor: Colors.white12,
                  thumbColor: Colors.white,
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                ),
                child: Slider(
                  value: posSec,
                  min: 0,
                  max: totalSec,
                  onChanged: (v) {
                    state.seekAudio(Duration(milliseconds: v.round()));
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      formatDuration(state.audioPosition),
                      style: const TextStyle(
                        fontSize: 12,
                        color: YoColors.textSecondary,
                      ),
                    ),
                    Text(
                      formatDuration(
                        state.audioDuration.inSeconds > 0
                            ? state.audioDuration
                            : Duration(seconds: song.durationSeconds),
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: YoColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    onPressed: state.toggleShuffle,
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: state.isShuffle
                          ? YoColors.primary
                          : YoColors.textSecondary,
                    ),
                  ),
                  IconButton(
                    onPressed: state.playPrevious,
                    iconSize: 40,
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  GestureDetector(
                    onTap: state.isAudioLoading ? null : state.togglePlayPause,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        gradient: YoColors.brandGradient,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x66FF2E63),
                            blurRadius: 20,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: state.isAudioLoading
                          ? const Padding(
                              padding: EdgeInsets.all(22),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              state.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: 40,
                              color: Colors.white,
                            ),
                    ),
                  ),
                  IconButton(
                    onPressed: state.playNext,
                    iconSize: 40,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                  IconButton(
                    onPressed: state.toggleRepeat,
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: state.isRepeat
                          ? YoColors.primary
                          : YoColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    ),
  );
}
