import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';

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
          QariPageHeader(
            title: 'Surahs',
            subtitle: '${surahs.length} chapters',
            palette: p,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: QariSearchField(
              controller: _search,
              hintText: 'Search Surahs (Al-Baqarah, البقرة, 2)...',
              onChanged: () => setState(() {}),
            ),
          ),
          Expanded(
            child: surahs.isEmpty
                ? QariEmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'No surah found',
                    message: 'Search by English name, Arabic name, or number 1–114.',
                    palette: p,
                    actionLabel: 'Clear search',
                    onAction: () {
                      _search.clear();
                      setState(() {});
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 116),
                    itemCount: surahs.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 0.7,
                      indent: 68,
                      endIndent: 16,
                      color: p.borderSubtle,
                    ),
                    itemBuilder: (context, i) {
                      final s = surahs[i];
                      final isPlaying = ctrl.currentTrack?.surah == s.id;
                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: isPlaying ? p.accentSoft : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 2,
                        ),
                        leading: SurahNumberBadge(
                          number: s.id,
                          palette: p,
                          active: isPlaying,
                          size: 38,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isPlaying ? p.accent : p.text,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (ctrl.store.settings.arabic && s.arabic.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                s.arabic,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                  color: isPlaying ? p.accent : p.accent2,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${s.pagesLabel}${s.pagesLabel.isNotEmpty ? ' · ' : ''}${s.revelation}',
                          style: TextStyle(
                            color: p.subtext,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: p.muted,
                          size: 20,
                        ),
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
        title: Text(widget.surah.name),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Row(
              children: [
                SurahNumberBadge(
                  number: widget.surah.id,
                  palette: p,
                  active: true,
                  size: 44,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.surah.arabic.isNotEmpty)
                        Text(
                          widget.surah.arabic,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      Text(
                        '${widget.surah.revelation}${widget.surah.pagesLabel.isNotEmpty ? ' · ${widget.surah.pagesLabel}' : ''} · ${picks.length} Qaris',
                        style: TextStyle(
                          color: p.subtext,
                          fontSize: 12.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: QariSearchField(
              controller: _search,
              hintText: 'Filter Qaris for this surah...',
              onChanged: () => setState(() {}),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
              itemCount: picks.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 0.7,
                indent: 72,
                endIndent: 16,
                color: p.borderSubtle,
              ),
              itemBuilder: (_, i) {
                final pick = picks[i];
                final tr = Track(
                  reciter: pick.reciter.id,
                  moshaf: pick.moshaf.id,
                  surah: widget.surah.id,
                );
                final isPlaying = ctrl.currentTrack == tr;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: isPlaying ? p.accentSoft : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  leading: QariAvatar(
                    name: pick.reciter.name,
                    palette: p,
                    highlight: isPlaying,
                  ),
                  title: Text(
                    pick.reciter.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isPlaying ? p.accent : p.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    ctrl.moshafLabel(pick.moshaf, short: true),
                    style: TextStyle(color: p.subtext, fontSize: 12.5),
                  ),
                  trailing: Icon(
                    isPlaying ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                    color: p.accent,
                  ),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    ctrl.playSurah(tr);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
