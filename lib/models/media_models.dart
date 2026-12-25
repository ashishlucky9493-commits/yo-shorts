class VideoQualityOption {
  final String label; // e.g., '1080p', '720p', '480p', '360p', '240p'
  final int height; // numeric height for sorting & smart selection
  final String url;
  final int approxBytes;

  const VideoQualityOption({
    required this.label,
    required this.height,
    required this.url,
    this.approxBytes = 0,
  });

  Map<String, dynamic> toJson() => {
        'label': label,
        'height': height,
        'url': url,
        'approxBytes': approxBytes,
      };

  factory VideoQualityOption.fromJson(Map<String, dynamic> j) =>
      VideoQualityOption(
        label: j['label'] as String? ?? 'Auto',
        height: (j['height'] as num?)?.toInt() ?? 480,
        url: j['url'] as String? ?? '',
        approxBytes: (j['approxBytes'] as num?)?.toInt() ?? 0,
      );
}

class ShortVideo {
  final String id;
  final String title;
  final String creator;
  final String category; // Action, Fighting, Comedy, Entertainment, Stunts
  final String description;
  final String videoUrl;
  final List<VideoQualityOption> qualities;
  final String thumbnailUrl;
  final String license;
  final int likes;
  final int views;
  final int durationSeconds;
  final int approxBytes;
  final bool isLocal;
  final String? localPath;

  const ShortVideo({
    required this.id,
    required this.title,
    required this.creator,
    required this.category,
    required this.description,
    required this.videoUrl,
    this.qualities = const [],
    required this.thumbnailUrl,
    this.license = 'CC / No Watermark',
    this.likes = 0,
    this.views = 0,
    this.durationSeconds = 0,
    this.approxBytes = 0,
    this.isLocal = false,
    this.localPath,
  });

  List<VideoQualityOption> get availableQualities {
    if (qualities.isNotEmpty) return qualities;
    return [
      VideoQualityOption(
        label: 'Auto',
        height: 720,
        url: videoUrl,
        approxBytes: approxBytes,
      ),
    ];
  }

  /// Picks the closest quality option at or below [target] (e.g. '1080p', '720p', '480p', '360p', 'Auto').
  VideoQualityOption pickQuality(String target) {
    final list = List<VideoQualityOption>.from(availableQualities)
      ..sort((a, b) => b.height.compareTo(a.height));
    if (target == 'Auto') {
      // Prefer 720p/1080p if available for crisp playback
      return list.firstWhere(
        (q) => q.height <= 1080 && q.height >= 720,
        orElse: () => list.first,
      );
    }
    final wanted = int.tryParse(target.replaceAll(RegExp(r'[^0-9]'), '')) ?? 1080;
    final exact = list.where((q) => q.label == target).toList();
    if (exact.isNotEmpty) return exact.first;
    final atOrBelow = list.where((q) => q.height <= wanted).toList();
    if (atOrBelow.isNotEmpty) return atOrBelow.first;
    return list.last;
  }

  String get maxQualityLabel {
    final sorted = List<VideoQualityOption>.from(availableQualities)
      ..sort((a, b) => b.height.compareTo(a.height));
    return sorted.first.label;
  }

  ShortVideo copyWith({
    bool? isLocal,
    String? localPath,
    int? approxBytes,
    int? likes,
    String? videoUrl,
    List<VideoQualityOption>? qualities,
  }) {
    return ShortVideo(
      id: id,
      title: title,
      creator: creator,
      category: category,
      description: description,
      videoUrl: videoUrl ?? this.videoUrl,
      qualities: qualities ?? this.qualities,
      thumbnailUrl: thumbnailUrl,
      license: license,
      likes: likes ?? this.likes,
      views: views,
      durationSeconds: durationSeconds,
      approxBytes: approxBytes ?? this.approxBytes,
      isLocal: isLocal ?? this.isLocal,
      localPath: localPath ?? this.localPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'creator': creator,
        'category': category,
        'description': description,
        'videoUrl': videoUrl,
        'qualities': qualities.map((e) => e.toJson()).toList(),
        'thumbnailUrl': thumbnailUrl,
        'license': license,
        'likes': likes,
        'views': views,
        'durationSeconds': durationSeconds,
        'approxBytes': approxBytes,
        'localPath': localPath,
      };

  factory ShortVideo.fromJson(Map<String, dynamic> j) => ShortVideo(
        id: j['id'] as String,
        title: j['title'] as String? ?? 'Untitled Clip',
        creator: j['creator'] as String? ?? 'Creator',
        category: j['category'] as String? ?? 'Entertainment',
        description: j['description'] as String? ?? '',
        videoUrl: j['videoUrl'] as String? ?? '',
        qualities: ((j['qualities'] as List?) ?? const [])
            .map((e) => VideoQualityOption.fromJson(e as Map<String, dynamic>))
            .toList(),
        thumbnailUrl: j['thumbnailUrl'] as String? ?? '',
        license: j['license'] as String? ?? 'CC / No Watermark',
        likes: (j['likes'] as num?)?.toInt() ?? 0,
        views: (j['views'] as num?)?.toInt() ?? 0,
        durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
        approxBytes: (j['approxBytes'] as num?)?.toInt() ?? 0,
        isLocal: j['localPath'] != null,
        localPath: j['localPath'] as String?,
      );
}

class SongTrack {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String genre;
  final String streamUrl;
  final String artworkUrl;
  final int durationSeconds;
  final bool isPreview; // true = 30s iTunes preview, false = full-length song
  final bool canDownload; // respects artist download permission
  final String sourceLabel;
  final bool isLocal;
  final String? localPath;
  final int fileBytes;

  const SongTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.album = 'YO Music',
    this.genre = 'Pop',
    required this.streamUrl,
    this.artworkUrl = '',
    this.durationSeconds = 0,
    this.isPreview = false,
    this.canDownload = true,
    this.sourceLabel = 'Full Song',
    this.isLocal = false,
    this.localPath,
    this.fileBytes = 0,
  });

  SongTrack copyWith({
    bool? isLocal,
    String? localPath,
    int? fileBytes,
  }) {
    return SongTrack(
      id: id,
      title: title,
      artist: artist,
      album: album,
      genre: genre,
      streamUrl: streamUrl,
      artworkUrl: artworkUrl,
      durationSeconds: durationSeconds,
      isPreview: isPreview,
      canDownload: canDownload,
      sourceLabel: sourceLabel,
      isLocal: isLocal ?? this.isLocal,
      localPath: localPath ?? this.localPath,
      fileBytes: fileBytes ?? this.fileBytes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'genre': genre,
        'streamUrl': streamUrl,
        'artworkUrl': artworkUrl,
        'durationSeconds': durationSeconds,
        'isPreview': isPreview,
        'canDownload': canDownload,
        'sourceLabel': sourceLabel,
        'localPath': localPath,
        'fileBytes': fileBytes,
      };

  factory SongTrack.fromJson(Map<String, dynamic> j) => SongTrack(
        id: j['id'] as String,
        title: j['title'] as String? ?? 'Unknown Track',
        artist: j['artist'] as String? ?? 'Unknown Artist',
        album: j['album'] as String? ?? 'YO Music',
        genre: j['genre'] as String? ?? 'Music',
        streamUrl: j['streamUrl'] as String? ?? '',
        artworkUrl: j['artworkUrl'] as String? ?? '',
        durationSeconds: (j['durationSeconds'] as num?)?.toInt() ?? 0,
        isPreview: j['isPreview'] as bool? ?? false,
        canDownload: j['canDownload'] as bool? ?? true,
        sourceLabel: j['sourceLabel'] as String? ?? 'Full Song',
        isLocal: j['localPath'] != null,
        localPath: j['localPath'] as String?,
        fileBytes: (j['fileBytes'] as num?)?.toInt() ?? 0,
      );
}
