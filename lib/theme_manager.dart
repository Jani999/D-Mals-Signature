import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// THEME MANAGER — Singleton untuk manage dark/light mode
// Tidak perlu duplikat kode — Flutter ThemeData handle semuanya otomatis
// ═══════════════════════════════════════════════════════════════════════════════
class ThemeManager extends ChangeNotifier {
  ThemeManager._();
  static final instance = ThemeManager._();

  bool _isDark = false;
  bool get isDark => _isDark;

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
  }

  void setDark(bool value) {
    if (_isDark == value) return;
    _isDark = value;
    notifyListeners();
  }

  // ── Light Theme ─────────────────────────────────────────────────────────────
  static ThemeData get lightTheme => ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Georgia',
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF3E2723),
          secondary: Color(0xFFD7CCC8),
          surface: Color(0xFFF5F5F5),
          onSurface: Color(0xFF1A1A1A),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F5F5),
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF3E2723)),
          titleTextStyle: TextStyle(
            color: Color(0xFF3E2723),
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
          ),
        ),
        cardColor: Colors.white,
        dividerColor: const Color(0xFFD7CCC8),
        iconTheme: const IconThemeData(color: Color(0xFF3E2723)),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF1A1A1A)),
          bodyMedium: TextStyle(color: Color(0xFF1A1A1A)),
        ),
      );

  // ── Dark Theme ──────────────────────────────────────────────────────────────
  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1208),
        fontFamily: 'Georgia',
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFD7CCC8),
          secondary: Color(0xFF5D4037),
          surface: Color(0xFF2C1F14),
          onSurface: Color(0xFFF5F0EB),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1208),
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFFD7CCC8)),
          titleTextStyle: TextStyle(
            color: Color(0xFFD7CCC8),
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Georgia',
          ),
        ),
        cardColor: const Color(0xFF2C1F14),
        dividerColor: const Color(0xFF5D4037),
        iconTheme: const IconThemeData(color: Color(0xFFD7CCC8)),
        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFFF5F0EB)),
          bodyMedium: TextStyle(color: Color(0xFFF5F0EB)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════════════════════
// APP COLORS — Adaptive colors yang otomatis berubah sesuai tema
// Pakai ini di semua widget instead of hardcode warna
// ═══════════════════════════════════════════════════════════════════════════════
class AdaptiveColors {
  final BuildContext context;
  AdaptiveColors(this.context);

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  Color get background =>
      isDark ? const Color(0xFF1A1208) : const Color(0xFFF5F5F5);

  Color get cardBg => isDark ? const Color(0xFF2C1F14) : Colors.white;

  Color get primary =>
      isDark ? const Color(0xFFD7CCC8) : const Color(0xFF3E2723);

  Color get accent =>
      isDark ? const Color(0xFF5D4037) : const Color(0xFFD7CCC8);

  Color get textPrimary =>
      isDark ? const Color(0xFFF5F0EB) : const Color(0xFF1A1A1A);

  Color get textMuted =>
      isDark ? const Color(0xFF9E8C7E) : const Color(0xFF9E9E9E);

  Color get border => isDark
      ? const Color(0xFF5D4037).withOpacity(0.5)
      : const Color(0xFFD7CCC8).withOpacity(0.6);

  Color get errorRed => const Color(0xFFE53935);
  Color get errorRedLight =>
      isDark ? const Color(0xFF3E1A1A) : const Color(0xFFFFEBEB);

  Color get successGreen => const Color(0xFF66BB6A);

  // Warna khusus untuk bottom nav, summary bar, dll
  Color get navBg => isDark ? const Color(0xFF231810) : Colors.white;

  // ── Tier pet (Minigame) — diredam agar serasi dengan cokelat/krem brand ──
  Color get tierCommon => const Color(0xFF5E9E5A);
  Color get tierRare => const Color(0xFF4A7FC1);
  Color get tierLegendA => const Color(0xFFF6C445);
  Color get tierLegendB => const Color(0xFFE9842F);
  List<Color> get tierLegendGradient => [tierLegendA, tierLegendB];

  // ── Dunia Minigame (pengecualian tematik: langit & pulau melayang) ──────
  List<Color> get skyGradient => isDark
      ? const [Color(0xFF1F2B45), Color(0xFF3A3352)]
      : const [Color(0xFF9FD3F0), Color(0xFFE6F4FB)];
  Color get islandGrass =>
      isDark ? const Color(0xFF4F7A45) : const Color(0xFF8CC26A);
  Color get islandGrassEdge =>
      isDark ? const Color(0xFF3E6337) : const Color(0xFF6FA552);
  Color get islandSoil =>
      isDark ? const Color(0xFF4A3322) : const Color(0xFF8D5A35);
  Color get islandSoilDark =>
      isDark ? const Color(0xFF33231A) : const Color(0xFF6B4226);
  Color get cloud => isDark ? const Color(0x33FFFFFF) : const Color(0xCCFFFFFF);
}
