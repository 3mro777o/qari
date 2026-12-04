import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';

class SettingsScreen extends StatelessWidget {
  final QariAppController ctrl;

  const SettingsScreen({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final st = ctrl.store.settings;
        final p = paletteById(st.theme);

        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 44),
            children: [
              QariSectionHeader(
                title: 'Theme',
                palette: p,
                count: 'Live preview',
              ),
              const SizedBox(height: 12),
              for (final pal in qariPalettes) _themeCard(pal, st.theme == pal.id),
              const SizedBox(height: 24),
              QariSectionHeader(title: 'Playback', palette: p),
              const SizedBox(height: 12),
              QariSurfaceGroup(
                palette: p,
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text('After a surah', style: TextStyle(color: p.text)),
                    trailing: DropdownButton<String>(
                      value: st.repeat,
                      dropdownColor: p.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'next', child: Text('Autoplay next')),
                        DropdownMenuItem(value: 'one', child: Text('Repeat surah')),
                        DropdownMenuItem(value: 'off', child: Text('Stop')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.updateSettings(st.copyWith(repeat: v));
                        }
                      },
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text('Playback speed', style: TextStyle(color: p.text)),
                    trailing: DropdownButton<double>(
                      value: [0.75, 1.0, 1.25, 1.5, 1.75, 2.0].contains(st.speed)
                          ? st.speed
                          : 1.0,
                      dropdownColor: p.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      items: [
                        for (final s in [0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
                          DropdownMenuItem(value: s, child: Text('${s}x')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.updateSettings(st.copyWith(speed: v));
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              QariSectionHeader(
                title: 'Preload & buffer',
                palette: p,
                count: st.preloadCount == 0
                    ? 'Off'
                    : '${st.preloadCount} × ${st.preloadMb} MB',
              ),
              const SizedBox(height: 12),
              QariSurfaceGroup(
                palette: p,
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      'Preload surahs ahead',
                      style: TextStyle(color: p.text),
                    ),
                    subtitle: Text(
                      'Ready upcoming surahs for instant Next',
                      style: TextStyle(color: p.subtext, fontSize: 12),
                    ),
                    trailing: DropdownButton<int>(
                      value: [0, 1, 2, 3, 5].contains(st.preloadCount)
                          ? st.preloadCount
                          : 2,
                      dropdownColor: p.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Off')),
                        DropdownMenuItem(value: 1, child: Text('1 surah')),
                        DropdownMenuItem(value: 2, child: Text('2 surahs')),
                        DropdownMenuItem(value: 3, child: Text('3 surahs')),
                        DropdownMenuItem(value: 5, child: Text('5 surahs')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.updateSettings(st.copyWith(preloadCount: v));
                        }
                      },
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      'Preload size per surah',
                      style: TextStyle(color: p.text),
                    ),
                    subtitle: Text(
                      'Initial chunk cached before switching',
                      style: TextStyle(color: p.subtext, fontSize: 12),
                    ),
                    trailing: DropdownButton<int>(
                      value: [1, 2, 3, 5, 10].contains(st.preloadMb)
                          ? st.preloadMb
                          : 3,
                      dropdownColor: p.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      items: const [
                        DropdownMenuItem(value: 1, child: Text('1 MB')),
                        DropdownMenuItem(value: 2, child: Text('2 MB')),
                        DropdownMenuItem(value: 3, child: Text('3 MB')),
                        DropdownMenuItem(value: 5, child: Text('5 MB')),
                        DropdownMenuItem(value: 10, child: Text('10 MB')),
                      ],
                      onChanged: st.preloadCount == 0
                          ? null
                          : (v) {
                              if (v != null) {
                                ctrl.updateSettings(st.copyWith(preloadMb: v));
                              }
                            },
                    ),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      'Playback buffer',
                      style: TextStyle(color: p.text),
                    ),
                    subtitle: Text(
                      'ExoPlayer forward buffer duration',
                      style: TextStyle(color: p.subtext, fontSize: 12),
                    ),
                    trailing: DropdownButton<int>(
                      value: [15, 30, 50, 90, 120].contains(st.bufferSec)
                          ? st.bufferSec
                          : 50,
                      dropdownColor: p.surfaceAlt,
                      underline: const SizedBox.shrink(),
                      style: TextStyle(
                        color: p.accent,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      items: const [
                        DropdownMenuItem(value: 15, child: Text('15s (Light)')),
                        DropdownMenuItem(value: 30, child: Text('30s')),
                        DropdownMenuItem(value: 50, child: Text('50s (Default)')),
                        DropdownMenuItem(value: 90, child: Text('90s')),
                        DropdownMenuItem(value: 120, child: Text('120s (Max)')),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          ctrl.updateSettings(st.copyWith(bufferSec: v));
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              QariSectionHeader(title: 'Catalog & display', palette: p),
              const SizedBox(height: 12),
              QariSurfaceGroup(
                palette: p,
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      'Show Arabic surah names',
                      style: TextStyle(color: p.text),
                    ),
                    value: st.arabic,
                    onChanged: (v) => ctrl.updateSettings(st.copyWith(arabic: v)),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    title: Text(
                      'Show all Qaris (including partial)',
                      style: TextStyle(color: p.text),
                    ),
                    value: st.showAll,
                    onChanged: (v) => ctrl.updateSettings(st.copyWith(showAll: v)),
                  ),
                  if (ctrl.availableLanguages.isNotEmpty)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      title: Text(
                        'Catalog language',
                        style: TextStyle(color: p.text),
                      ),
                      subtitle: Text(
                        st.lang,
                        style: TextStyle(color: p.subtext, fontSize: 12),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                      onTap: () => _pickLanguage(context, p),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _themeCard(QariPalette pal, bool selected) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: pal.bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? pal.accent : pal.borderSubtle,
          width: selected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          ctrl.updateSettings(ctrl.store.settings.copyWith(theme: pal.id));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Mini visual palette swatch
              Container(
                width: 48,
                height: 44,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: pal.borderSubtle),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _dot(pal.accent, 11),
                        const SizedBox(width: 4),
                        _dot(pal.accent2, 11),
                      ],
                    ),
                    Container(
                      height: 4,
                      width: 26,
                      decoration: BoxDecoration(
                        color: pal.text.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pal.name,
                      style: TextStyle(
                        color: pal.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pal.desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: pal.subtext, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (selected)
                Icon(Icons.check_circle_rounded, color: pal.accent, size: 22)
              else
                Icon(Icons.circle_outlined, color: pal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(Color c, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  void _pickLanguage(BuildContext context, QariPalette p) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Catalog language',
              style: TextStyle(
                color: p.text,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: ctrl.availableLanguages.length,
                itemBuilder: (_, i) {
                  final l = ctrl.availableLanguages[i];
                  final sel = ctrl.store.settings.lang == l.locale;
                  return ListTile(
                    title: Text(
                      l.nativeName.isNotEmpty
                          ? '${l.language} (${l.nativeName})'
                          : l.language,
                      style: TextStyle(
                        color: sel ? p.accent : p.text,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    trailing: Text(l.locale, style: TextStyle(color: p.muted)),
                    onTap: () {
                      Navigator.pop(context);
                      ctrl.updateSettings(
                        ctrl.store.settings.copyWith(lang: l.locale),
                        reload: true,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
