import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../services/app_state.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';

class DownloadsScreen extends StatefulWidget {
  final AppState state;

  const DownloadsScreen({super.key, required this.state});

  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> {
  int _segment = 0; // 0 = Videos, 1 = Songs

  @override
  Widget build(BuildContext context) {
    final videos = widget.state.downloads.downloadedVideos;
    final songs = widget.state.downloads.downloadedSongs;
    final totalBytes = widget.state.downloads.totalBytes;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                const Text(
                  'Offline Vault',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: YoColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: YoColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.storage_rounded,
                        size: 15,
                        color: YoColors.emerald,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        formatBytes(totalBytes),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Segmented switcher
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: YoColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: YoColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _SegButton(
                      label: 'Videos (${videos.length})',
                      icon: Icons.video_library_rounded,
                      selected: _segment == 0,
                      onTap: () => setState(() => _segment = 0),
                    ),
                  ),
                  Expanded(
                    child: _SegButton(
                      label: 'Songs (${songs.length})',
                      icon: Icons.library_music_rounded,
                      selected: _segment == 1,
                      onTap: () => setState(() => _segment = 1),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: _segment == 0
                ? (videos.isEmpty
                    ? _emptyState(
                        icon: Icons.download_for_offline_outlined,
                        title: 'No offline videos yet',
                        subtitle:
                            'Tap Download on any Short to save watermark-free MP4 clips here and to Movies/YO shorts.',
                        cta: 'Explore Shorts',
                        onTap: () => widget.state.setTab(0),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        itemCount: videos.length,
                        itemBuilder: (_, i) {
                          final v = videos[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: YoColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: YoColors.border),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(10),
                              onTap: () => widget.state.openVideoInShorts(v),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: const BoxDecoration(
                                    gradient: YoColors.brandGradient,
                                  ),
                                  child: v.thumbnailUrl.isNotEmpty
                                      ? Image.network(
                                          v.thumbnailUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(
                                            Icons.play_arrow_rounded,
                                            size: 32,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 32,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                              title: Text(
                                v.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '${v.category} • ${formatBytes(v.approxBytes)} • Offline',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: YoColors.emerald,
                                  ),
                                ),
                              ),
                              trailing: PopupMenuButton<String>(
                                color: YoColors.surfaceElevated,
                                onSelected: (action) async {
                                  if (action == 'share' && v.localPath != null) {
                                    SharePlus.instance.share(
                                      ShareParams(
                                        files: [XFile(v.localPath!)],
                                      ),
                                    );
                                  } else if (action == 'delete') {
                                    await widget.state.downloads
                                        .deleteVideo(v.id);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'share',
                                    child: Text('Share MP4'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Delete',
                                      style: TextStyle(color: Colors.redAccent),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ))
                : (songs.isEmpty
                    ? _emptyState(
                        icon: Icons.music_off_rounded,
                        title: 'No offline songs yet',
                        subtitle:
                            'Download songs in YO Music to listen anytime without internet — saved here and in Music/YO shorts.',
                        cta: 'Open YO Music',
                        onTap: () => widget.state.setTab(1),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        itemCount: songs.length,
                        itemBuilder: (_, i) {
                          final s = songs[i];
                          final isCurrent =
                              widget.state.currentSong?.id == s.id;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: YoColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isCurrent
                                    ? YoColors.primary
                                    : YoColors.border,
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              onTap: () => widget.state
                                  .playSong(s, newQueue: songs),
                              leading: YoArtwork(
                                url: s.artworkUrl,
                                size: 50,
                                radius: 12,
                              ),
                              title: Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent
                                      ? YoColors.primary
                                      : YoColors.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${s.artist} • ${formatBytes(s.fileBytes)} • Offline',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: YoColors.emerald,
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: YoColors.textSecondary,
                                ),
                                onPressed: () =>
                                    widget.state.downloads.deleteSong(s.id),
                              ),
                            ),
                          );
                        },
                      )),
          ),
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String cta,
    required VoidCallback onTap,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                color: YoColors.surfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(color: YoColors.border),
              ),
              child: Icon(icon, size: 38, color: YoColors.textMuted),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: YoColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: YoColors.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                cta,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegButton({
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
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          gradient: selected ? YoColors.brandGradient : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : YoColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : YoColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
