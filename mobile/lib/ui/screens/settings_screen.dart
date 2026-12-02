import 'package:material_ui/material_ui.dart';

import '../../core/player.dart';
import '../themes.dart';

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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              _header('Theme (Live Preview)', p),
              const SizedBox(height: 8),
              for (final pal in qariPalettes)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: st.theme == pal.id ? pal.accent : pal.border,
                      width: st.theme == pal.id ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _swatch(pal.accent),
                        const SizedBox(width: 4),
                        _swatch(pal.accent2),
                        const SizedBox(width: 4),
                        _swatch(pal.favorite),
                      ],
                    ),
                    title: Text(pal.name,
                        style: TextStyle(
                            color: pal.text, fontWeight: FontWeight.w700)),
                    subtitle: Text(pal.desc,
                        style: TextStyle(color: pal.subtext, fontSize: 12)),
                    trailing: st.theme == pal.id
                        ? Icon(Icons.check_circle_rounded, color: pal.accent)
                        : null,
                    onTap: () => ctrl.updateSettings(st.copyWith(theme: pal.id)),
                  ),
                ),
              const SizedBox(height: 16),
              _header('Playback', p),
              const SizedBox(height: 8),
              _card(
                p,
                Column(
                  children: [
                    ListTile(
                      title: Text('After a surah', style: TextStyle(color: p.text)),
                      trailing: DropdownButton<String>(
                        value: st.repeat,
                        dropdownColor: p.surfaceAlt,
                        underline: const SizedBox.shrink(),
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
                    Divider(height: 1, color: p.border),
                    ListTile(
                      title: Text('Playback speed', style: TextStyle(color: p.text)),
                      trailing: DropdownButton<double>(
                        value: [0.75, 1.0, 1.25, 1.5, 1.75, 2.0].contains(st.speed)
                            ? st.speed
                            : 1.0,
                        dropdownColor: p.surfaceAlt,
                        underline: const SizedBox.shrink(),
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
              ),
              const SizedBox(height: 16),
              _header('Catalog & Display', p),
              const SizedBox(height: 8),
              _card(
                p,
                Column(
                  children: [
                    SwitchListTile(
                      title: Text('Show Arabic surah names',
                          style: TextStyle(color: p.text)),
                      value: st.arabic,
                      onChanged: (v) =>
                          ctrl.updateSettings(st.copyWith(arabic: v)),
                    ),
                    Divider(height: 1, color: p.border),
                    SwitchListTile(
                      title: Text('Show all Qaris (including partial)',
                          style: TextStyle(color: p.text)),
                      value: st.showAll,
                      onChanged: (v) =>
                          ctrl.updateSettings(st.copyWith(showAll: v)),
                    ),
                    if (ctrl.availableLanguages.isNotEmpty) ...[
                      Divider(height: 1, color: p.border),
                      ListTile(
                        title: Text('Catalog language',
                            style: TextStyle(color: p.text)),
                        subtitle: Text(st.lang,
                            style: TextStyle(color: p.subtext, fontSize: 12)),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                        onTap: () => _pickLanguage(context, p),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(String t, QariPalette p) => Text(
        t.toUpperCase(),
        style: TextStyle(
          color: p.subtext,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      );

  Widget _swatch(Color c) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      );

  Widget _card(QariPalette p, Widget child) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: child,
      );

  void _pickLanguage(BuildContext context, QariPalette p) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      builder: (_) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: ctrl.availableLanguages.length,
          itemBuilder: (_, i) {
            final l = ctrl.availableLanguages[i];
            final sel = ctrl.store.settings.lang == l.locale;
            return ListTile(
              title: Text(
                l.nativeName.isNotEmpty ? '${l.language} (${l.nativeName})' : l.language,
                style: TextStyle(
                    color: sel ? p.accent : p.text,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w400),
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
    );
  }
}
