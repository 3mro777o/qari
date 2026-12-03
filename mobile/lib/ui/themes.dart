import 'package:material_ui/material_ui.dart';

class QariPalette {
  final String id;
  final String name;
  final String desc;
  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color accent;
  final Color accent2;
  final Color success;
  final Color text;
  final Color subtext;
  final Color muted;
  final Color border;
  final Color favorite;
  final Color live;
  final Color warn;

  const QariPalette({
    required this.id,
    required this.name,
    required this.desc,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.accent,
    required this.accent2,
    required this.success,
    required this.text,
    required this.subtext,
    required this.muted,
    required this.border,
    required this.favorite,
    required this.live,
    required this.warn,
  });

  /// Hairline border for quiet surfaces (preserves crisp borders on high-contrast).
  Color get borderSubtle =>
      id == 'contrast' ? border : border.withValues(alpha: 0.34);

  /// Subtle tinted card highlight for active/featured states.
  Color get accentSoft => accent.withValues(alpha: id == 'contrast' ? 0.24 : 0.13);

  Color get accent2Soft => accent2.withValues(alpha: id == 'contrast' ? 0.22 : 0.14);

  ThemeData toThemeData() {
    final scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: bg,
      secondary: accent2,
      onSecondary: bg,
      surface: surface,
      onSurface: text,
      surfaceContainerHighest: surfaceAlt,
      error: live,
      onError: text,
      outline: borderSubtle,
      outlineVariant: borderSubtle,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      cardColor: surface,
      dividerColor: borderSubtle,
      splashColor: accent.withValues(alpha: 0.08),
      highlightColor: accent.withValues(alpha: 0.05),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: text,
          fontSize: 26,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          height: 1.2,
        ),
        titleLarge: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          color: text,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        bodyMedium: TextStyle(
          color: text,
          fontSize: 14,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          color: subtext,
          fontSize: 12,
          height: 1.35,
        ),
        labelMedium: TextStyle(
          color: subtext,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        height: 66,
        indicatorColor: accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return IconThemeData(color: sel ? accent : subtext, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final sel = states.contains(WidgetState.selected);
          return TextStyle(
            color: sel ? accent : subtext,
            fontSize: 11,
            fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted, fontSize: 14),
        prefixIconColor: subtext,
        suffixIconColor: subtext,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent.withValues(alpha: 0.8), width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accentSoft,
        side: BorderSide(color: borderSubtle),
        labelStyle: TextStyle(color: text, fontSize: 13, fontWeight: FontWeight.w500),
        secondaryLabelStyle: TextStyle(color: accent, fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? accentSoft : surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? accent : subtext;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: borderSubtle)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: bg,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          minimumSize: const Size(48, 46),
          side: BorderSide(color: borderSubtle),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: accent,
        inactiveTrackColor: borderSubtle,
        thumbColor: accent,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayColor: accent.withValues(alpha: 0.18),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceAlt,
        contentTextStyle: TextStyle(color: text, fontSize: 13, fontWeight: FontWeight.w500),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderSubtle),
        ),
      ),
    );
  }
}

/// Exact 5 palettes from desktop qari (`internal/ui/theme.go`).
const qariPalettes = <QariPalette>[
  QariPalette(
    id: 'mihrab',
    name: 'Mihrab',
    desc: 'Warm gilded gold, alabaster and sage (default)',
    bg: Color(0xFF141210),
    surface: Color(0xFF1E1A16),
    surfaceAlt: Color(0xFF28231D),
    accent: Color(0xFFDFAA4B),
    accent2: Color(0xFF6BB892),
    success: Color(0xFF6BB892),
    text: Color(0xFFEDE6D6),
    subtext: Color(0xFFAEA596),
    muted: Color(0xFF736B5E),
    border: Color(0xFF524A3E),
    favorite: Color(0xFFF0C153),
    live: Color(0xFFE06C5A),
    warn: Color(0xFFE3A857),
  ),
  QariPalette(
    id: 'andalus',
    name: 'Al-Andalus',
    desc: 'Alhambra terracotta, glazed turquoise and ivory',
    bg: Color(0xFF101619),
    surface: Color(0xFF182126),
    surfaceAlt: Color(0xFF212D33),
    accent: Color(0xFFE08A5A),
    accent2: Color(0xFF4ABBB2),
    success: Color(0xFF6EC490),
    text: Color(0xFFEFECE4),
    subtext: Color(0xFFA6B0B6),
    muted: Color(0xFF6B767E),
    border: Color(0xFF404E56),
    favorite: Color(0xFFE8BA5A),
    live: Color(0xFFE56B6F),
    warn: Color(0xFFE8BA5A),
  ),
  QariPalette(
    id: 'lapis',
    name: 'Samarkand Lapis',
    desc: 'Timurid lapis azure, gold leaf and moonlit silk',
    bg: Color(0xFF0E1320),
    surface: Color(0xFF161D2F),
    surfaceAlt: Color(0xFF1F2840),
    accent: Color(0xFF74A8F8),
    accent2: Color(0xFFE3BC64),
    success: Color(0xFF6FC79A),
    text: Color(0xFFE6ECF6),
    subtext: Color(0xFF9BA9C0),
    muted: Color(0xFF66738B),
    border: Color(0xFF3D4B66),
    favorite: Color(0xFFE8C468),
    live: Color(0xFFEA7575),
    warn: Color(0xFFE3BC64),
  ),
  QariPalette(
    id: 'madinah',
    name: 'Madinah',
    desc: 'Luminous emerald, soft brass and warm pearl',
    bg: Color(0xFF0D1712),
    surface: Color(0xFF14221B),
    surfaceAlt: Color(0xFF1C2F26),
    accent: Color(0xFF52CA8E),
    accent2: Color(0xFFDCBC6C),
    success: Color(0xFF66DA9E),
    text: Color(0xFFE8F0EC),
    subtext: Color(0xFF9BB0A5),
    muted: Color(0xFF637A6E),
    border: Color(0xFF344C40),
    favorite: Color(0xFFE6C66C),
    live: Color(0xFFE27268),
    warn: Color(0xFFDCBC6C),
  ),
  QariPalette(
    id: 'contrast',
    name: 'High Contrast',
    desc: 'White, vivid gold and electric cyan, crisp borders',
    bg: Color(0xFF000000),
    surface: Color(0xFF111111),
    surfaceAlt: Color(0xFF1C1C1C),
    accent: Color(0xFFFFD700),
    accent2: Color(0xFF00F0FF),
    success: Color(0xFF39FF14),
    text: Color(0xFFFFFFFF),
    subtext: Color(0xFFE0E0E0),
    muted: Color(0xFFB0B0B0),
    border: Color(0xFFB8B8B8),
    favorite: Color(0xFFFFD700),
    live: Color(0xFFFF5555),
    warn: Color(0xFFFFD700),
  ),
];

QariPalette paletteById(String id) {
  final lower = id.toLowerCase().trim();
  for (final p in qariPalettes) {
    if (p.id == lower || p.name.toLowerCase() == lower) return p;
  }
  return qariPalettes.first;
}
