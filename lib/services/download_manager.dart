import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_models.dart';

class DownloadManager extends ChangeNotifier {
  static const _videosKey = 'yo_downloaded_videos_v1';
  static const _songsKey = 'yo_downloaded_songs_v1';
  static const _channel = MethodChannel('com.yoshorts.app/media');

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 10),
      headers: const {'User-Agent': 'YOShortsApp/1.0 (Android)'},
    ),
  );

  final Map<String, double> _progress = {}; // id -> 0.0..1.0
  final Map<String, CancelToken> _tokens = {};
  final Map<String, ShortVideo> _videos = {};
  final Map<String, SongTrack> _songs = {};

  bool _initialized = false;

  List<ShortVideo> get downloadedVideos => _videos.values.toList().reversed.toList();
  List<SongTrack> get downloadedSongs => _songs.values.toList().reversed.toList();

  bool isDownloading(String id) => _progress.containsKey(id);
  double progressFor(String id) => _progress[id] ?? 0.0;
  bool isVideoDownloaded(String id) => _videos.containsKey(id);
  bool isSongDownloaded(String id) => _songs.containsKey(id);

  ShortVideo? localVideo(String id) => _videos[id];
  SongTrack? localSong(String id) => _songs[id];

  int get totalBytes {
    int total = 0;
    for (final v in _videos.values) {
      total += v.approxBytes;
    }
    for (final s in _songs.values) {
      total += s.fileBytes;
    }
    return total;
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    final prefs = await SharedPreferences.getInstance();

    final vRaw = prefs.getString(_videosKey);
    if (vRaw != null) {
      try {
        final list = jsonDecode(vRaw) as List;
        for (final item in list) {
          final v = ShortVideo.fromJson(item as Map<String, dynamic>);
          if (v.localPath != null && File(v.localPath!).existsSync()) {
            _videos[v.id] = v;
          }
        }
      } catch (_) {}
    }

    final sRaw = prefs.getString(_songsKey);
    if (sRaw != null) {
      try {
        final list = jsonDecode(sRaw) as List;
        for (final item in list) {
          final s = SongTrack.fromJson(item as Map<String, dynamic>);
          if (s.localPath != null && File(s.localPath!).existsSync()) {
            _songs[s.id] = s;
          }
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _videosKey,
      jsonEncode(_videos.values.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _songsKey,
      jsonEncode(_songs.values.map((e) => e.toJson()).toList()),
    );
  }

  String _safeName(String input, String ext) {
    final base = input
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\- ]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final clipped = base.isEmpty ? 'yo_media' : (base.length > 48 ? base.substring(0, 48) : base);
    return '$clipped.$ext';
  }

  Future<Directory> _mediaDir(String sub) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/yo_shorts/$sub');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  void cancelDownload(String id) {
    _tokens[id]?.cancel('Cancelled by user');
    _tokens.remove(id);
    _progress.remove(id);
    notifyListeners();
  }

  Future<bool> downloadVideo(
    ShortVideo video, {
    VideoQualityOption? quality,
    bool alsoExport = true,
  }) async {
    if (_videos.containsKey(video.id) || _progress.containsKey(video.id)) {
      return true;
    }

    final targetUrl = quality?.url ?? video.videoUrl;
    final qLabel = quality?.label ?? video.maxQualityLabel;
    final token = CancelToken();
    _tokens[video.id] = token;
    _progress[video.id] = 0.01;
    notifyListeners();

    try {
      final dir = await _mediaDir('videos');
      final fileName = _safeName('${video.title}_${qLabel}_${video.id}', 'mp4');
      final path = '${dir.path}/$fileName';

      await _dio.download(
        targetUrl,
        path,
        cancelToken: token,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            _progress[video.id] = (received / total).clamp(0.01, 0.99);
            notifyListeners();
          }
        },
      );

      final file = File(path);
      final actualBytes = await file.length();
      final saved = video.copyWith(
        isLocal: true,
        localPath: path,
        approxBytes: actualBytes,
      );
      _videos[video.id] = saved;
      _tokens.remove(video.id);
      _progress.remove(video.id);
      await _persist();
      notifyListeners();

      if (alsoExport) {
        await exportToGallery(path: path, fileName: fileName, isVideo: true);
      }
      return true;
    } catch (_) {
      _tokens.remove(video.id);
      _progress.remove(video.id);
      notifyListeners();
      return false;
    }
  }

  Future<bool> downloadSong(SongTrack song, {bool alsoExport = true}) async {
    if (_songs.containsKey(song.id) || _progress.containsKey(song.id)) {
      return true;
    }

    final token = CancelToken();
    _tokens[song.id] = token;
    _progress[song.id] = 0.01;
    notifyListeners();

    try {
      final dir = await _mediaDir('music');
      final ext = song.streamUrl.toLowerCase().contains('.m4a') ? 'm4a' : 'mp3';
      final fileName = _safeName('${song.title}_${song.artist}', ext);
      final path = '${dir.path}/$fileName';

      await _dio.download(
        song.streamUrl,
        path,
        cancelToken: token,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            _progress[song.id] = (received / total).clamp(0.01, 0.99);
            notifyListeners();
          }
        },
      );

      final file = File(path);
      final actualBytes = await file.length();
      final saved = song.copyWith(
        isLocal: true,
        localPath: path,
        fileBytes: actualBytes,
      );
      _songs[song.id] = saved;
      _tokens.remove(song.id);
      _progress.remove(song.id);
      await _persist();
      notifyListeners();

      if (alsoExport) {
        await exportToGallery(path: path, fileName: fileName, isVideo: false);
      }
      return true;
    } catch (_) {
      _tokens.remove(song.id);
      _progress.remove(song.id);
      notifyListeners();
      return false;
    }
  }

  Future<String?> exportToGallery({
    required String path,
    required String fileName,
    required bool isVideo,
  }) async {
    try {
      final mime = isVideo
          ? 'video/mp4'
          : (fileName.endsWith('.m4a') ? 'audio/mp4' : 'audio/mpeg');
      final res = await _channel.invokeMethod<String>('exportToGallery', {
        'path': path,
        'fileName': fileName,
        'mimeType': mime,
        'isVideo': isVideo,
      });
      return res;
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteVideo(String id) async {
    final v = _videos.remove(id);
    if (v?.localPath != null) {
      final f = File(v!.localPath!);
      if (f.existsSync()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteSong(String id) async {
    final s = _songs.remove(id);
    if (s?.localPath != null) {
      final f = File(s!.localPath!);
      if (f.existsSync()) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    await _persist();
    notifyListeners();
  }
}
