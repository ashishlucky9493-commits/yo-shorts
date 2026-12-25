import 'package:dio/dio.dart';

class SubtitleCue {
  final Duration start;
  final Duration end;
  final String text;

  const SubtitleCue({
    required this.start,
    required this.end,
    required this.text,
  });
}

class SubtitleService {
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      headers: const {'User-Agent': 'YOShortsApp/1.2 (Android)'},
    ),
  );

  final Map<String, List<SubtitleCue>> _cache = {};

  Future<List<SubtitleCue>> loadSubtitles(String url) async {
    if (url.isEmpty) return const [];
    if (_cache.containsKey(url)) return _cache[url]!;
    try {
      final resp = await _dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );
      final raw = resp.data ?? '';
      final cues = parseSrtOrVtt(raw);
      _cache[url] = cues;
      return cues;
    } catch (_) {
      return const [];
    }
  }

  static List<SubtitleCue> parseSrtOrVtt(String raw) {
    final normalized = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceFirst(RegExp(r'^WEBVTT[^\n]*\n+'), '');
    final blocks = normalized.split(RegExp(r'\n{2,}'));
    final cues = <SubtitleCue>[];

    final timeRegex = RegExp(
      r'(\d{1,2}:)?(\d{2}):(\d{2})[,.](\d{3})\s*-->\s*(\d{1,2}:)?(\d{2}):(\d{2})[,.](\d{3})',
    );

    for (final block in blocks) {
      final lines = block.trim().split('\n');
      if (lines.isEmpty) continue;
      int timeLineIdx = -1;
      RegExpMatch? match;
      for (int i = 0; i < lines.length; i++) {
        final m = timeRegex.firstMatch(lines[i]);
        if (m != null) {
          timeLineIdx = i;
          match = m;
          break;
        }
      }
      if (match == null || timeLineIdx < 0 || timeLineIdx + 1 >= lines.length) {
        continue;
      }

      final start = _toDuration(
        match.group(1),
        match.group(2)!,
        match.group(3)!,
        match.group(4)!,
      );
      final end = _toDuration(
        match.group(5),
        match.group(6)!,
        match.group(7)!,
        match.group(8)!,
      );
      final text = lines
          .sublist(timeLineIdx + 1)
          .join(' ')
          .replaceAll(RegExp(r'<[^>]*>'), '')
          .trim();
      if (text.isNotEmpty) {
        cues.add(SubtitleCue(start: start, end: end, text: text));
      }
    }
    return cues;
  }

  static Duration _toDuration(
    String? hoursRaw,
    String minsRaw,
    String secsRaw,
    String msRaw,
  ) {
    final h = hoursRaw == null
        ? 0
        : int.tryParse(hoursRaw.replaceAll(':', '')) ?? 0;
    final m = int.tryParse(minsRaw) ?? 0;
    final s = int.tryParse(secsRaw) ?? 0;
    final ms = int.tryParse(msRaw) ?? 0;
    return Duration(hours: h, minutes: m, seconds: s, milliseconds: ms);
  }

  static String? activeCaption(List<SubtitleCue> cues, Duration position) {
    for (final cue in cues) {
      if (position >= cue.start && position <= cue.end) {
        return cue.text;
      }
    }
    return null;
  }
}
