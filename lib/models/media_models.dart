class ShortVideo {
  final String id;
  final String title;
  final String creator;
  final String category; // Action, Comedy, Entertainment, Stunts
  final String description;
  final String videoUrl;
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
    required this.thumbnailUrl,
    this.license = 'CC / No Watermark',
    this.likes = 0,
    this.views = 0,
    this.durationSeconds = 0,
    this.approxBytes = 0,
    this.isLocal = false,
    this.localPath,
  });

  ShortVideo copyWith({
    bool? isLocal,
    String? localPath,
    int? approxBytes,
    int? likes,
  }) {
    return ShortVideo(
      id: id,
      title: title,
      creator: creator,
      category: category,
      description: description,
      videoUrl: videoUrl,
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
  final bool isPreview; // true = 30s iTunes preview, false = full-length MP3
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
    this.sourceLabel = 'Free Full MP3',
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
        sourceLabel: j['sourceLabel'] as String? ?? 'Free Full MP3',
        isLocal: j['localPath'] != null,
        localPath: j['localPath'] as String?,
        fileBytes: (j['fileBytes'] as num?)?.toInt() ?? 0,
      );
}
