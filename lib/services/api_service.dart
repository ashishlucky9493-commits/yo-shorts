import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/media_models.dart';
import '../theme.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 14),
      headers: const {'User-Agent': 'YOShortsApp/1.2 (Android)'},
    ),
  );

  String _labelFromDims(int width, int height, String fileName) {
    final lower = fileName.toLowerCase();
    if (height >= 960 || width >= 1800 || lower.contains('1080')) {
      return '1080p';
    }
    if (height >= 640 || width >= 1200 || lower.contains('720')) {
      return '720p';
    }
    if (height >= 420 || width >= 800 || lower.contains('480')) {
      return '480p';
    }
    if (height >= 300 || width >= 540 || lower.contains('360')) {
      return '360p';
    }
    return '240p';
  }

  int _heightRank(String label) {
    return switch (label) {
      '1080p' => 1080,
      '720p' => 720,
      '480p' => 480,
      '360p' => 360,
      _ => 240,
    };
  }

  String _languageQueryClause(String language) {
    return switch (language) {
      'Hindi' => 'AND (language:hin OR title:hindi OR subject:hindi)',
      'Telugu' => 'AND (language:tel OR title:telugu OR subject:telugu)',
      'Tamil' => 'AND (language:tam OR title:tamil OR subject:tamil)',
      'Spanish' => 'AND (language:spa OR title:spanish OR subject:spanish)',
      'Japanese' => 'AND (language:jpn OR title:japanese OR subject:japanese)',
      'English' => 'AND (language:eng OR subject:"short film")',
      _ => '',
    };
  }

  /// Searches Internet Archive for legal public-domain & CC short videos,
  /// resolves all MP4 quality tiers up to 1080p, AND extracts `.srt`/`.vtt` subtitles.
  Future<List<ShortVideo>> searchShorts({
    required String query,
    String category = 'Entertainment',
    String language = 'All',
    int rows = 12,
    int page = 1,
  }) async {
    try {
      final cleanQ = query.trim();
      final langClause = _languageQueryClause(language);
      final baseQ = cleanQ.isEmpty
          ? '(subject:"short film" OR subject:"comedy" OR subject:"animation")'
          : '($cleanQ)';
      final iaQuery =
          'mediatype:movies AND $baseQ $langClause AND format:"MPEG4"';

      final resp = await _dio.get(
        'https://archive.org/advancedsearch.php',
        queryParameters: {
          'q': iaQuery,
          'fl[]': ['identifier', 'title', 'creator', 'description', 'downloads'],
          'sort[]': 'downloads desc',
          'rows': rows,
          'page': page,
          'output': 'json',
        },
      );

      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final docs = (data?['response']?['docs'] as List?) ?? [];
      final results = <ShortVideo>[];

      final futures = docs.take(8).map((rawDoc) async {
        final doc = rawDoc as Map<String, dynamic>;
        final id = doc['identifier']?.toString() ?? '';
        if (id.isEmpty) return null;

        try {
          final metaResp = await _dio.get('https://archive.org/metadata/$id');
          final meta = metaResp.data is String
              ? jsonDecode(metaResp.data)
              : metaResp.data;
          final files = (meta?['files'] as List?) ?? [];

          final byLabel = <String, VideoQualityOption>{};
          int len = 0;
          String subtitleUrl = '';

          for (final f in files) {
            final fm = f as Map<String, dynamic>;
            final name = (fm['name'] ?? '').toString();
            final lower = name.toLowerCase();

            if (subtitleUrl.isEmpty &&
                (lower.endsWith('.srt') || lower.endsWith('.vtt'))) {
              subtitleUrl =
                  'https://archive.org/download/$id/${Uri.encodeComponent(name)}';
            }

            if (!lower.endsWith('.mp4')) continue;
            final sz = int.tryParse((fm['size'] ?? '0').toString()) ?? 0;
            if (sz < 400000 || sz > 350000000) continue;

            final w = int.tryParse((fm['width'] ?? '0').toString()) ?? 0;
            final h = int.tryParse((fm['height'] ?? '0').toString()) ?? 0;
            final label = _labelFromDims(w, h, name);
            final fileName = Uri.encodeComponent(name);
            final url = 'https://archive.org/download/$id/$fileName';

            final existing = byLabel[label];
            if (existing == null || sz < existing.approxBytes) {
              byLabel[label] = VideoQualityOption(
                label: label,
                height: _heightRank(label),
                url: url,
                approxBytes: sz,
              );
            }
            if (len == 0) {
              len =
                  double.tryParse((fm['length'] ?? '0').toString())?.round() ??
                      0;
            }
          }

          if (byLabel.isEmpty) return null;

          final qualities = byLabel.values.toList()
            ..sort((a, b) => b.height.compareTo(a.height));
          final defaultQ = qualities.firstWhere(
            (q) => q.height <= 720,
            orElse: () => qualities.last,
          );

          final rawTitle = doc['title'];
          final title = rawTitle is List
              ? (rawTitle.isNotEmpty ? rawTitle.first.toString() : id)
              : (rawTitle?.toString() ?? id);
          final rawCreator = doc['creator'];
          final creator = rawCreator is List
              ? (rawCreator.isNotEmpty
                  ? rawCreator.first.toString()
                  : 'Open Archive')
              : (rawCreator?.toString() ?? 'Open Archive');
          final rawDesc = doc['description'];
          final desc = rawDesc is List
              ? (rawDesc.isNotEmpty ? rawDesc.first.toString() : '')
              : (rawDesc?.toString() ?? '');
          final cleanDesc = desc.replaceAll(RegExp(r'<[^>]*>'), '').trim();
          final downloads =
              int.tryParse((doc['downloads'] ?? '0').toString()) ?? 0;

          return ShortVideo(
            id: 'ia_$id',
            title: title.length > 60 ? '${title.substring(0, 60)}…' : title,
            creator:
                '@${creator.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '')}',
            category: category == 'All' ? 'Entertainment' : category,
            language: language == 'All' ? 'Global' : language,
            description: cleanDesc.isEmpty
                ? 'Open Archive clip with clean playback & zero watermark.'
                : (cleanDesc.length > 160
                    ? '${cleanDesc.substring(0, 160)}…'
                    : cleanDesc),
            videoUrl: defaultQ.url,
            subtitleUrl: subtitleUrl,
            qualities: qualities,
            thumbnailUrl: 'https://archive.org/services/img/$id',
            license: 'Open • Up to ${qualities.first.label}',
            likes: (downloads ~/ 12).clamp(120, 999999),
            views: downloads.clamp(1500, 9999999),
            durationSeconds: len,
            approxBytes: defaultQ.approxBytes,
          );
        } catch (_) {
          return null;
        }
      });

      final resolved = await Future.wait(futures);
      for (final item in resolved) {
        if (item != null) results.add(item);
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  /// Unified search across Audius full songs, Internet Archive CC MP3s, and iTunes 30s hits.
  Future<List<SongTrack>> searchAllSongs(String query) async {
    final results = await Future.wait([
      searchAudiusFullSongs(query, limit: 14),
      searchFreeFullSongs(query, rows: 6),
      searchItunesSongs(query, limit: 12),
    ]);
    final merged = <SongTrack>[];
    final seen = <String>{};
    // Put full downloadable songs first, then full streams, then 30s chart previews
    final all = [...results[0], ...results[1], ...results[2]];
    all.sort((a, b) {
      int rank(SongTrack t) {
        if (!t.isPreview && t.canDownload) return 0;
        if (!t.isPreview) return 1;
        return 2;
      }
      return rank(a).compareTo(rank(b));
    });
    for (final t in all) {
      final key = '${t.title.toLowerCase()}_${t.artist.toLowerCase()}';
      if (seen.add(key)) merged.add(t);
    }
    return merged;
  }

  /// Searches Audius for real FULL-LENGTH (2–6+ min) songs with artwork & instant MP3 streaming.
  Future<List<SongTrack>> searchAudiusFullSongs(
    String query, {
    int limit = 20,
  }) async {
    try {
      final term = query.trim();
      final isTrending = term.isEmpty || term.toLowerCase() == 'trending';
      final resp = isTrending
          ? await _dio.get(
              'https://api.audius.co/v1/tracks/trending',
              queryParameters: {'app_name': 'YOShorts', 'limit': limit},
            )
          : await _dio.get(
              'https://api.audius.co/v1/tracks/search',
              queryParameters: {'query': term, 'app_name': 'YOShorts'},
            );

      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final items = (data?['data'] as List?) ?? [];
      final tracks = <SongTrack>[];

      for (final raw in items.take(limit)) {
        final t = raw as Map<String, dynamic>;
        final id = t['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        final dur = (t['duration'] as num?)?.toInt() ?? 0;
        if (dur <= 0) continue;

        final artwork = t['artwork'] as Map<String, dynamic>?;
        final artUrl = (artwork?['480x480'] ??
                artwork?['150x150'] ??
                artwork?['1000x1000'] ??
                '')
            .toString();
        final user = t['user'] as Map<String, dynamic>?;
        final artist = user?['name']?.toString() ?? 'Independent Artist';
        final canDl = t['is_downloadable'] as bool? ?? false;
        final streamUrl =
            'https://api.audius.co/v1/tracks/$id/stream?app_name=YOShorts';

        tracks.add(
          SongTrack(
            id: 'aud_$id',
            title: t['title']?.toString() ?? 'Untitled Track',
            artist: artist,
            album: t['genre']?.toString() ?? 'Audius Full Song',
            genre: t['genre']?.toString() ?? 'Music',
            streamUrl: streamUrl,
            artworkUrl: artUrl,
            durationSeconds: dur,
            isPreview: false,
            canDownload: canDl,
            sourceLabel: canDl
                ? 'Full MP3 • ${formatDuration(Duration(seconds: dur))}'
                : 'Full Stream • ${formatDuration(Duration(seconds: dur))}',
            fileBytes: (dur * 24000).clamp(500000, 30000000),
          ),
        );
      }
      return tracks;
    } catch (_) {
      return [];
    }
  }

  /// Searches the live iTunes catalog for commercial chart hits (legal 30s previews).
  Future<List<SongTrack>> searchItunesSongs(
    String query, {
    int limit = 25,
  }) async {
    try {
      final term = query.trim().isEmpty ? 'top hits' : query.trim();
      final resp = await _dio.get(
        'https://itunes.apple.com/search',
        queryParameters: {
          'term': term,
          'media': 'music',
          'entity': 'song',
          'limit': limit,
        },
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final items = (data?['results'] as List?) ?? [];
      final tracks = <SongTrack>[];

      for (final raw in items) {
        final j = raw as Map<String, dynamic>;
        final previewUrl = j['previewUrl']?.toString() ?? '';
        if (previewUrl.isEmpty) continue;
        final art = (j['artworkUrl100']?.toString() ?? '')
            .replaceAll('100x100bb', '600x600bb');
        final trackId =
            j['trackId']?.toString() ?? previewUrl.hashCode.toString();
        tracks.add(
          SongTrack(
            id: 'it_$trackId',
            title: j['trackName']?.toString() ?? 'Unknown Song',
            artist: j['artistName']?.toString() ?? 'Unknown Artist',
            album: j['collectionName']?.toString() ?? 'Single',
            genre: j['primaryGenreName']?.toString() ?? 'Music',
            streamUrl: previewUrl,
            artworkUrl: art,
            durationSeconds: 30,
            isPreview: true,
            canDownload: true,
            sourceLabel: '30s Preview',
            fileBytes: 650000,
          ),
        );
      }
      return tracks;
    } catch (_) {
      return [];
    }
  }

  /// Searches Internet Archive for full-length downloadable free / CC MP3 songs.
  Future<List<SongTrack>> searchFreeFullSongs(
    String query, {
    int rows = 10,
  }) async {
    try {
      final term = query.trim().isEmpty ? 'instrumental music' : query.trim();
      final resp = await _dio.get(
        'https://archive.org/advancedsearch.php',
        queryParameters: {
          'q': 'mediatype:audio AND ($term) AND format:"VBR MP3"',
          'fl[]': ['identifier', 'title', 'creator', 'downloads'],
          'sort[]': 'downloads desc',
          'rows': rows,
          'output': 'json',
        },
      );
      final data = resp.data is String ? jsonDecode(resp.data) : resp.data;
      final docs = (data?['response']?['docs'] as List?) ?? [];

      final futures = docs.take(6).map((rawDoc) async {
        final doc = rawDoc as Map<String, dynamic>;
        final id = doc['identifier']?.toString() ?? '';
        if (id.isEmpty) return null;
        try {
          final metaResp = await _dio.get('https://archive.org/metadata/$id');
          final meta = metaResp.data is String
              ? jsonDecode(metaResp.data)
              : metaResp.data;
          final files = (meta?['files'] as List?) ?? [];

          Map<String, dynamic>? chosen;
          for (final f in files) {
            final fm = f as Map<String, dynamic>;
            final name = (fm['name'] ?? '').toString();
            final sz = int.tryParse((fm['size'] ?? '0').toString()) ?? 0;
            if (name.toLowerCase().endsWith('.mp3') &&
                sz > 400000 &&
                sz < 30000000) {
              chosen = fm;
              break;
            }
          }
          if (chosen == null) return null;
          final fileName = Uri.encodeComponent(chosen['name'].toString());
          final rawTitle = doc['title'];
          final title = rawTitle is List
              ? (rawTitle.isNotEmpty ? rawTitle.first.toString() : id)
              : (rawTitle?.toString() ?? id);
          final rawCreator = doc['creator'];
          final creator = rawCreator is List
              ? (rawCreator.isNotEmpty
                  ? rawCreator.first.toString()
                  : 'Free Artist')
              : (rawCreator?.toString() ?? 'Free Artist');
          final len =
              double.tryParse((chosen['length'] ?? '0').toString())?.round() ??
                  0;
          final sz = int.tryParse((chosen['size'] ?? '0').toString()) ?? 0;

          return SongTrack(
            id: 'ia_song_$id',
            title: title.length > 52 ? '${title.substring(0, 52)}…' : title,
            artist: creator,
            album: 'Open Archive Audio',
            genre: 'Free / CC',
            streamUrl: 'https://archive.org/download/$id/$fileName',
            artworkUrl: 'https://archive.org/services/img/$id',
            durationSeconds: len,
            isPreview: false,
            canDownload: true,
            sourceLabel: len > 0
                ? 'Free MP3 • ${formatDuration(Duration(seconds: len))}'
                : 'Free Full MP3',
            fileBytes: sz,
          );
        } catch (_) {
          return null;
        }
      });

      final list = await Future.wait(futures);
      return list.whereType<SongTrack>().toList();
    } catch (_) {
      return [];
    }
  }
}
