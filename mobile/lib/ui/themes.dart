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

  ThemeData toThemeData() {
    final scheme = ColorScheme.dark(
      primary: accent,
      onPrimary: bg,
      secondary: accent2,
      onSecondary: bg,
      surface: surface,
      onSurface: text,
      error: live,
      onError: text,
      outline: border,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      cardColor: surface,
      dividerColor: border,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: text,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: accent.withValues(alpha: 0.18),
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
        hintStyle: TextStyle(color: muted),
        prefixIconColor: subtext,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accent.withValues(alpha: 0.22),
        side: BorderSide(color: border),
        labelStyle: TextStyle(color: text, fontSize: 13),
        secondaryLabelStyle: TextStyle(color: accent, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        inactiveTrackColor: border,
        thumbColor: accent,
        overlayColor: accent.withValues(alpha: 0.2),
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
