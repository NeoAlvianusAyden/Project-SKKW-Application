import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SkkwColors {
  static const navy900 = Color(0xFF0B2240);
  static const navy700 = Color(0xFF16396B);
  static const navy500 = Color(0xFF2F5E9E);
  static const navy100 = Color(0xFFE4ECF6);
  static const amber500 = Color(0xFFF5A524);
  static const amber100 = Color(0xFFFEF3DC);
  static const sos = Color(0xFFB42318);
  static const ink = Color(0xFF0E1A2B);
  static const inkMuted = Color(0xFF526073);
  static const line = Color(0xFFD9E0E8);
  static const ground = Color(0xFFF3F5F8);
  static const surface = Color(0xFFFFFFFF);

  static const riskAman = Color(0xFF2F9E5C);
  static const riskSedang = Color(0xFFF5A524);
  static const riskTinggi = Color(0xFFC2410C);
  static const riskKritis = Color(0xFF8E1B12);

  // Peta Kerawanan: hijau rendah, kuning sedang, oranye tinggi, merah sangat tinggi, abu-abu belum ada data
  static const kerawananRendah = Color(0xFF2F9E5C);
  static const kerawananSedang = Color(0xFFEAB308);
  static const kerawananTinggi = Color(0xFFEA580C);
  static const kerawananSangatTinggi = Color(0xFFB91C1C);
  static const kerawananKosong = Color(0xFF9AA5B1);

  /// [kategori]: rendah | sedang | tinggi | sangat_tinggi dari backend; null = data belum tersedia.
  static Color kerawananColor(String? kategori) => switch (kategori) {
        'rendah' => kerawananRendah,
        'sedang' => kerawananSedang,
        'tinggi' => kerawananTinggi,
        'sangat_tinggi' => kerawananSangatTinggi,
        _ => kerawananKosong,
      };

  /// (latar pill, teks pill) untuk kategori kerawanan
  static (Color, Color) kerawananPill(String? kategori) => switch (kategori) {
        'rendah' => (const Color(0xFFDDF3E6), const Color(0xFF14532D)),
        'sedang' => (const Color(0xFFFEF6C7), const Color(0xFF713F12)),
        'tinggi' => (const Color(0xFFFFE6D5), const Color(0xFF9A3412)),
        'sangat_tinggi' => (const Color(0xFFFDE7E5), const Color(0xFF8E1B12)),
        _ => (const Color(0xFFE9EDF1), const Color(0xFF3F4B5A)),
      };

  static Color riskColor(int score) {
    if (score >= 85) return riskKritis;
    if (score >= 65) return riskTinggi;
    if (score >= 40) return riskSedang;
    return riskAman;
  }

  static String riskLabel(int score) {
    if (score >= 85) return 'Kritis';
    if (score >= 65) return 'Tinggi';
    if (score >= 40) return 'Sedang';
    return 'Aman';
  }

  /// (latar pill, teks pill) untuk skala RSI
  static (Color, Color) riskPill(int score) {
    if (score >= 85) return (const Color(0xFFFDE7E5), const Color(0xFF8E1B12));
    if (score >= 65) return (const Color(0xFFFDEBDD), const Color(0xFF9A3412));
    if (score >= 40) return (const Color(0xFFFEF3DC), const Color(0xFF7C4A03));
    return (const Color(0xFFDDF3E6), const Color(0xFF14532D));
  }
}

TextStyle monoStyle({double size = 13, FontWeight weight = FontWeight.w600, Color? color}) =>
    GoogleFonts.jetBrainsMono(fontSize: size, fontWeight: weight, color: color ?? SkkwColors.ink);

ThemeData buildSkkwTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SkkwColors.navy700,
      primary: SkkwColors.navy700,
      secondary: SkkwColors.amber500,
      error: SkkwColors.sos,
      surface: SkkwColors.surface,
    ),
    scaffoldBackgroundColor: SkkwColors.ground,
  );

  final text = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: SkkwColors.ink, displayColor: SkkwColors.ink);

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(fontSize: 28, fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
      bodyLarge: text.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
      bodyMedium: text.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w500),
      bodySmall: text.bodySmall?.copyWith(fontSize: 13, fontWeight: FontWeight.w500, color: SkkwColors.inkMuted),
      labelSmall: text.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: SkkwColors.navy900,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: SkkwColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SkkwColors.line),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: SkkwColors.navy700,
        foregroundColor: Colors.white,
        disabledBackgroundColor: SkkwColors.navy700.withValues(alpha: 0.5),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: SkkwColors.navy700,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: SkkwColors.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: SkkwColors.navy100,
      side: const BorderSide(color: SkkwColors.line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SkkwColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SkkwColors.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SkkwColors.navy700, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SkkwColors.sos, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: SkkwColors.sos, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: SkkwColors.surface,
      indicatorColor: SkkwColors.navy100,
      labelTextStyle: WidgetStatePropertyAll(
        GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
