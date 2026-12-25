import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/seed_catalog.dart';
import '../models/media_models.dart';
import 'download_manager.dart';

class AppState extends ChangeNotifier {
  static const _likesKey = 'yo_liked_ids_v1';
  static const _savedKey = 'yo_saved_ids_v1';
  static const _customShortsKey = 'yo_custom_shorts_v1';
  static const _qualityKey = 'yo_video_quality_v1';
  static const _languageKey = 'yo_video_language_v1';
  static const _subtitlesKey = 'yo_subtitles_enabled_v1';
  static const _mediaChannel = MethodChannel('com.yoshorts.app/media');

  final DownloadManager downloads;
  final AudioPlayer audioPlayer = AudioPlayer();

  int currentTab = 0;
  String selectedShortCategory = 'All';
  String selectedLanguage = 'All';
  String preferredQuality = 'Auto'; // Auto, 1080p, 720p, 480p, 360p
  bool subtitlesEnabled = true;
  bool isMuted = false;

  // Fresh shuffled seed ordering generated on every app launch
  late List<ShortVideo> _shuffledSeeds;

  final Set<String> likedIds = {};
  final Set<String> savedIds = {};
  final List<ShortVideo> customShorts = [];
  final List<ShortVideo> extraShorts = [];

  ShortVideo? pendingFocusVideo;
  int shuffleEpoch = 0;

  // Audio player state
  List<SongTrack> queue = List<SongTrack>.from(SeedCatalog.featuredSongs);
  SongTrack? currentSong;
  bool isPlaying = false;
  bool isAudioLoading = false;
  bool isShuffle = false;
  bool isRepeat = false;
  Duration audioPosition = Duration.zero;
  Duration audioDuration = Duration.zero;

  AppState({required this.downloads}) {
    _reshuffleSeedsInternal();
  }

  void _reshuffleSeedsInternal() {
    _shuffledSeeds = List<ShortVideo>.from(SeedCatalog.shorts)
      ..shuffle(Random(DateTime.now().microsecondsSinceEpoch));
  }

  void reshuffleFeed() {
    _reshuffleSeedsInternal();
    extraShorts.shuffle(Random(DateTime.now().microsecondsSinceEpoch));
    shuffleEpoch++;
    notifyListeners();
  }

  List<ShortVideo> get allShorts {
    final map = <String, ShortVideo>{};
    for (final v in [...customShorts, ..._shuffledSeeds, ...extraShorts]) {
      final local = downloads.localVideo(v.id);
      map[v.id] = local ?? v;
    }
    return map.values.toList();
  }

  List<ShortVideo> get filteredShorts {
    var list = allShorts;
    if (selectedShortCategory != 'All') {
      list = list
          .where((v) =>
              v.category.toLowerCase() == selectedShortCategory.toLowerCase())
          .toList();
    }
    if (selectedLanguage != 'All') {
      final langMatch = list
          .where((v) =>
              v.language.toLowerCase() == selectedLanguage.toLowerCase() ||
              v.language.toLowerCase() == 'global')
          .toList();
      if (langMatch.isNotEmpty) {
        list = langMatch;
      }
    }
    return list;
  }

  Future<void> init() async {
    await downloads.init();
    final prefs = await SharedPreferences.getInstance();
    likedIds.addAll(prefs.getStringList(_likesKey) ?? const []);
    savedIds.addAll(prefs.getStringList(_savedKey) ?? const []);
    preferredQuality = prefs.getString(_qualityKey) ?? 'Auto';
    selectedLanguage = prefs.getString(_languageKey) ?? 'All';
    subtitlesEnabled = prefs.getBool(_subtitlesKey) ?? true;

    final cRaw = prefs.getString(_customShortsKey);
    if (cRaw != null) {
      try {
        final list = jsonDecode(cRaw) as List;
        customShorts.addAll(
          list.map((e) => ShortVideo.fromJson(e as Map<String, dynamic>)),
        );
      } catch (_) {}
    }

    // Receive Lock-Screen Notification & Home-Screen Widget button taps
    _mediaChannel.setMethodCallHandler((call) async {
      if (call.method == 'onMediaAction') {
        final action = call.arguments?.toString() ?? '';
        switch (action) {
          case 'play_pause':
            await togglePlayPause();
            break;
          case 'next':
            await playNext();
            break;
          case 'prev':
            await playPrevious();
            break;
          case 'stop':
            await stopAudio();
            break;
        }
      }
    });

    // Enable smooth background audio playback on Android
    try {
      await audioPlayer.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
    } catch (_) {}

    audioPlayer.onPlayerStateChanged.listen((state) {
      isPlaying = state == PlayerState.playing;
      if (state == PlayerState.playing || state == PlayerState.paused) {
        isAudioLoading = false;
      }
      _syncNativeMediaControls();
      notifyListeners();
    });
    audioPlayer.onPositionChanged.listen((pos) {
      audioPosition = pos;
      notifyListeners();
    });
    audioPlayer.onDurationChanged.listen((dur) {
      audioDuration = dur;
      _syncNativeMediaControls();
      notifyListeners();
    });
    audioPlayer.onPlayerComplete.listen((_) {
      if (isRepeat && currentSong != null) {
        playSong(currentSong!, newQueue: queue);
      } else {
        playNext();
      }
    });

    notifyListeners();
  }

  Future<void> _syncNativeMediaControls() async {
    final song = currentSong;
    if (song == null) return;
    try {
      await _mediaChannel.invokeMethod('updateMediaNotification', {
        'title': song.title,
        'artist': song.artist,
        'isPlaying': isPlaying,
        'durationMs': audioDuration.inMilliseconds > 0
            ? audioDuration.inMilliseconds
            : song.durationSeconds * 1000,
        'positionMs': audioPosition.inMilliseconds,
      });
    } catch (_) {}
  }

  void setTab(int index) {
    currentTab = index;
    notifyListeners();
  }

  void setShortCategory(String cat) {
    selectedShortCategory = cat;
    notifyListeners();
  }

  Future<void> setSelectedLanguage(String language) async {
    selectedLanguage = language;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language);
  }

  Future<void> toggleSubtitles() async {
    subtitlesEnabled = !subtitlesEnabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_subtitlesKey, subtitlesEnabled);
  }

  Future<void> setPreferredQuality(String quality) async {
    preferredQuality = quality;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_qualityKey, quality);
  }

  void toggleMute() {
    isMuted = !isMuted;
    notifyListeners();
  }

  void openVideoInShorts(ShortVideo video) {
    if (!allShorts.any((v) => v.id == video.id)) {
      extraShorts.insert(0, video);
    }
    selectedShortCategory = 'All';
    selectedLanguage = 'All';
    pendingFocusVideo = video;
    currentTab = 0;
    notifyListeners();
  }

  void clearPendingFocusVideo() {
    pendingFocusVideo = null;
  }

  void appendDiscoveredShorts(List<ShortVideo> items) {
    final existingIds = allShorts.map((e) => e.id).toSet();
    bool added = false;
    for (final v in items) {
      if (!existingIds.contains(v.id)) {
        extraShorts.add(v);
        existingIds.add(v.id);
        added = true;
      }
    }
    if (added) notifyListeners();
  }

  Future<void> addCustomShort({
    required String title,
    required String url,
    required String category,
  }) async {
    final item = ShortVideo(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: title.trim().isEmpty ? 'My Custom Short' : title.trim(),
      creator: '@you',
      category: category,
      language: 'English',
      description: 'Added via direct watermark-free URL inside YO shorts.',
      videoUrl: url.trim(),
      thumbnailUrl: '',
      license: 'Direct URL • No Watermark',
      likes: 1,
      views: 1,
    );
    customShorts.insert(0, item);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customShortsKey,
      jsonEncode(customShorts.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
    openVideoInShorts(item);
  }

  Future<void> toggleLike(String id) async {
    if (likedIds.contains(id)) {
      likedIds.remove(id);
    } else {
      likedIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_likesKey, likedIds.toList());
  }

  Future<void> toggleSave(String id) async {
    if (savedIds.contains(id)) {
      savedIds.remove(id);
    } else {
      savedIds.add(id);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedKey, savedIds.toList());
  }

  Future<void> playSong(SongTrack song, {List<SongTrack>? newQueue}) async {
    if (newQueue != null && newQueue.isNotEmpty) {
      queue = List<SongTrack>.from(newQueue);
    } else if (!queue.any((e) => e.id == song.id)) {
      queue.insert(0, song);
    }

    final local = downloads.localSong(song.id);
    final target = local ?? song;
    currentSong = target;
    audioPosition = Duration.zero;
    audioDuration = Duration(seconds: target.durationSeconds);
    isAudioLoading = true;
    notifyListeners();
    _syncNativeMediaControls();

    try {
      await audioPlayer.stop();
      if (target.localPath != null && File(target.localPath!).existsSync()) {
        await audioPlayer.play(DeviceFileSource(target.localPath!));
      } else {
        await audioPlayer.play(UrlSource(target.streamUrl));
      }
    } catch (_) {
      isAudioLoading = false;
      isPlaying = false;
      notifyListeners();
      _syncNativeMediaControls();
    }
  }

  Future<void> togglePlayPause() async {
    if (currentSong == null) return;
    if (isPlaying) {
      await audioPlayer.pause();
    } else {
      await audioPlayer.resume();
    }
    _syncNativeMediaControls();
  }

  Future<void> pauseAudioIfPlaying() async {
    if (isPlaying) {
      await audioPlayer.pause();
    }
  }

  Future<void> seekAudio(Duration position) async {
    await audioPlayer.seek(position);
    audioPosition = position;
    _syncNativeMediaControls();
    notifyListeners();
  }

  Future<void> playNext() async {
    if (queue.isEmpty) return;
    if (isShuffle && queue.length > 1) {
      final idx = Random().nextInt(queue.length);
      await playSong(queue[idx], newQueue: queue);
      return;
    }
    final idx = queue.indexWhere((e) => e.id == currentSong?.id);
    final nextIdx = idx < 0 ? 0 : (idx + 1) % queue.length;
    await playSong(queue[nextIdx], newQueue: queue);
  }

  Future<void> playPrevious() async {
    if (queue.isEmpty) return;
    if (audioPosition.inSeconds > 4) {
      await seekAudio(Duration.zero);
      return;
    }
    final idx = queue.indexWhere((e) => e.id == currentSong?.id);
    final prevIdx = idx <= 0 ? queue.length - 1 : idx - 1;
    await playSong(queue[prevIdx], newQueue: queue);
  }

  void toggleShuffle() {
    isShuffle = !isShuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    isRepeat = !isRepeat;
    notifyListeners();
  }

  Future<void> stopAudio() async {
    await audioPlayer.stop();
    currentSong = null;
    isPlaying = false;
    isAudioLoading = false;
    audioPosition = Duration.zero;
    try {
      await _mediaChannel.invokeMethod('stopMediaNotification');
    } catch (_) {}
    notifyListeners();
  }

  @override
  void dispose() {
    audioPlayer.dispose();
    super.dispose();
  }
}
