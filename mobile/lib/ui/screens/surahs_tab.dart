import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';

class SurahsTab extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const SurahsTab({super.key, required this.ctrl, required this.palette});

  @override
  State<SurahsTab> createState() => _SurahsTabState();
}

class _SurahsTabState extends State<SurahsTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;
    final surahs = ctrl.filteredSurahs(_search.text);

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search Surahs (Al-Baqarah, البقرة, 2)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: surahs.length,
              itemBuilder: (context, i) {
                final s = surahs[i];
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.border),
                  ),
                  child: ListTile(
                    dense: true,
                    leading: SizedBox(
                      width: 34,
                      child: Text(
                        s.id.toString().padLeft(3, '0'),
                        style: TextStyle(
                            color: p.accent, fontWeight: FontWeight.w700),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(s.name,
                              style: TextStyle(
                                  color: p.text, fontWeight: FontWeight.w600)),
                        ),
                        if (ctrl.store.settings.arabic && s.arabic.isNotEmpty)
                          Text(
                            s.arabic,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(color: p.accent2, fontSize: 14),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '${s.pagesLabel}${s.pagesLabel.isNotEmpty ? ' · ' : ''}${s.revelation}',
                      style: TextStyle(color: p.subtext, fontSize: 11),
                    ),
                    trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => SurahQarisScreen(
                          ctrl: ctrl,
                          palette: p,
                          surah: s,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SurahQarisScreen extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;
  final SurahEntry surah;

  const SurahQarisScreen({
    super.key,
    required this.ctrl,
    required this.palette,
    required this.surah,
  });

  @override
  State<SurahQarisScreen> createState() => _SurahQarisScreenState();
}

class _SurahQarisScreenState extends State<SurahQarisScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;
    final picks = ctrl.qarisForSurah(widget.surah.id, _search.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${widget.surah.id.toString().padLeft(3, '0')} · ${widget.surah.name}'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Filter Qaris for this surah...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
              itemCount: picks.length,
              itemBuilder: (_, i) {
                final pick = picks[i];
                final tr = Track(
                  reciter: pick.reciter.id,
                  moshaf: pick.moshaf.id,
                  surah: widget.surah.id,
                );
                final isPlaying = ctrl.currentTrack == tr;
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: isPlaying ? p.surfaceAlt : p.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isPlaying ? p.accent : p.border),
                  ),
                  child: ListTile(
                    title: Text(pick.reciter.name,
                        style: TextStyle(
                            color: isPlaying ? p.accent : p.text,
                            fontWeight: FontWeight.w600)),
                    subtitle: Text(ctrl.moshafLabel(pick.moshaf, short: true),
                        style: TextStyle(color: p.subtext, fontSize: 12)),
                    trailing: Icon(Icons.play_arrow_rounded, color: p.accent),
                    onTap: () => ctrl.playSurah(tr),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
