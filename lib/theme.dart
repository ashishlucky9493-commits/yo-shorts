import 'package:flutter/material.dart';

class YoColors {
  static const Color bg = Color(0xFF09090D);
  static const Color surface = Color(0xFF13131B);
  static const Color surfaceElevated = Color(0xFF1C1C27);
  static const Color border = Color(0xFF282838);

  static const Color primary = Color(0xFFFF2E63);
  static const Color secondary = Color(0xFFFF7A00);
  static const Color violet = Color(0xFF7C4DFF);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color emerald = Color(0xFF00E676);

  static const Color textPrimary = Color(0xFFF6F6FA);
  static const Color textSecondary = Color(0xFF9E9EB3);
  static const Color textMuted = Color(0xFF6B6B82);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetGradient = LinearGradient(
    colors: [Color(0xFF7C4DFF), Color(0xFFFF2E63)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient actionGradient = LinearGradient(
    colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient comedyGradient = LinearGradient(
    colors: [Color(0xFFF7971E), Color(0xFFFFD200)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient entertainmentGradient = LinearGradient(
    colors: [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient stuntsGradient = LinearGradient(
    colors: [Color(0xFF00C6FF), Color(0xFF0072FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

ThemeData buildYoTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: YoColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: YoColors.primary,
      secondary: YoColors.secondary,
      surface: YoColors.surface,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: YoColors.textPrimary,
    ),
    useMaterial3: true,
    splashColor: YoColors.primary.withValues(alpha: 0.14),
    highlightColor: Colors.transparent,
    appBarTheme: const AppBarTheme(
      backgroundColor: YoColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: YoColors.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: YoColors.surfaceElevated,
      contentTextStyle: const TextStyle(
        color: YoColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      behavior: SnackBarBehavior.floating,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: YoColors.surface,
      hintStyle: const TextStyle(color: YoColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: YoColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: YoColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: YoColors.primary, width: 1.5),
      ),
    ),
  );
}

String formatDuration(Duration d) {
  final totalSeconds = d.inSeconds;
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
