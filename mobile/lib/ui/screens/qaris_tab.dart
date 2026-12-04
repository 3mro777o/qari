import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';

class QarisTab extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const QarisTab({super.key, required this.ctrl, required this.palette});

  @override
  State<QarisTab> createState() => _QarisTabState();
}

class _QarisTabState extends State<QarisTab> {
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
    final qaris = ctrl.filteredQaris(_search.text);
    final st = ctrl.store.settings;

    return SafeArea(
      child: Column(
        children: [
          QariPageHeader(
            title: 'Qaris',
            subtitle: '${qaris.length} reciters',
            palette: p,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: QariSearchField(
              controller: _search,
              hintText: 'Search Qaris (English or العربية)...',
              onChanged: () => setState(() {}),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                FilterChip(
                  label: Text(st.showAll ? 'All Qaris' : 'Well-known'),
                  selected: st.showAll,
                  onSelected: (v) {
                    HapticFeedback.selectionClick();
                    ctrl.updateSettings(st.copyWith(showAll: v));
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: Icon(Icons.sort_rounded, size: 16, color: p.accent),
                  label: Text(
                    st.sort == 'name'
                        ? 'A–Z'
                        : (st.sort == 'updated' ? 'Updated' : 'Popular'),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    const modes = ['popular', 'name', 'updated'];
                    final next =
                        modes[(modes.indexOf(st.sort) + 1) % modes.length];
                    ctrl.updateSettings(st.copyWith(sort: next));
                  },
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: Icon(Icons.filter_list_rounded,
                      size: 16, color: p.accent2),
                  label: Text(
                    st.rewaya == 0
                        ? 'All riwayat'
                        : ctrl.riwayahName(
                            Moshaf(
                              id: 0,
                              name: '',
                              rewayaId: st.rewaya,
                              server: '',
                              surahTotal: 0,
                              moshafType: 0,
                              surahList: '',
                            ),
                            short: true,
                          ),
                  ),
                  onPressed: () => _pickRiwayah(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: qaris.isEmpty
                ? QariEmptyState(
                    icon: Icons.person_search_rounded,
                    title: 'No matching Qaris',
                    message:
                        'Try a different spelling or switch to All Qaris above.',
                    palette: p,
                    actionLabel: _search.text.isNotEmpty ? 'Clear search' : null,
                    onAction: _search.text.isNotEmpty
                        ? () {
                            _search.clear();
                            setState(() {});
                          }
                        : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 116),
                    itemCount: qaris.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 0.7,
                      indent: 72,
                      endIndent: 16,
                      color: p.borderSubtle,
                    ),
                    itemBuilder: (context, i) {
                      final r = qaris[i];
                      final fav = ctrl.store.favorites.contains(r.id);
                      final mo = ctrl.bestMoshaf(r, rewaya: st.rewaya);
                      final active = ctrl.currentTrack?.reciter == r.id;

                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: active ? p.accentSoft : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        leading: QariAvatar(
                          name: r.name,
                          palette: p,
                          highlight: active,
                        ),
                        title: Text(
                          r.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: active ? p.accent : p.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        subtitle: Text(
                          mo != null
                              ? '${ctrl.moshafLabel(mo, short: true)} · ${mo.surahTotal} surahs'
                              : '${r.moshaf.length} recordings',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.subtext,
                            fontSize: 12.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            fav ? Icons.star_rounded : Icons.star_border_rounded,
                            color: fav ? p.favorite : p.muted,
                            size: 22,
                          ),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            ctrl.toggleFavoriteQari(r.id);
                          },
                        ),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => QariDetailScreen(
                              ctrl: ctrl,
                              palette: p,
                              reciter: r,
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

  void _pickRiwayah(BuildContext context) {
    final opts = widget.ctrl.riwayaOptions();
    final p = widget.palette;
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
              'Filter by riwayah',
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
                itemCount: opts.length,
                itemBuilder: (_, i) {
                  final o = opts[i];
                  final sel = widget.ctrl.store.settings.rewaya == o.id;
                  return ListTile(
                    title: Text(
                      o.name,
                      style: TextStyle(
                        color: sel ? p.accent : p.text,
                        fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    trailing: Text(
                      '${o.count}',
                      style: TextStyle(
                        color: p.muted,
                        fontSize: 12,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    onTap: () {
                      widget.ctrl.updateSettings(
                        widget.ctrl.store.settings.copyWith(rewaya: o.id),
                      );
                      Navigator.pop(context);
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

class QariDetailScreen extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;
  final ReciterEntry reciter;

  const QariDetailScreen({
    super.key,
    required this.ctrl,
    required this.palette,
    required this.reciter,
  });

  @override
  State<QariDetailScreen> createState() => _QariDetailScreenState();
}

class _QariDetailScreenState extends State<QariDetailScreen> {
  late Moshaf _selectedMoshaf;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedMoshaf = widget.ctrl.bestMoshaf(
          widget.reciter,
          rewaya: widget.ctrl.store.settings.rewaya,
        ) ??
        widget.reciter.moshaf.first;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final fav = ctrl.store.favorites.contains(widget.reciter.id);
        final surahs = ctrl.filteredSurahs(
          _search.text,
          onlyIds: _selectedMoshaf.sortedSurahs,
        );
        final heard = ctrl.heardForMoshaf(widget.reciter.id, _selectedMoshaf.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.reciter.name),
            backgroundColor: Color.alphaBlend(
              p.accent.withValues(alpha: 0.14),
              p.bg,
            ),
            actions: [
              IconButton(
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? p.favorite : p.subtext,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  ctrl.toggleFavoriteQari(widget.reciter.id);
                },
              ),
            ],
          ),
          body: Column(
            children: [
              // Spotify-style Artist header with Random Surah & Play buttons
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      p.accent.withValues(alpha: 0.14),
                      p.bg,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        QariAvatar(
                          name: widget.reciter.name,
                          palette: p,
                          size: 56,
                          highlight: true,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ctrl.moshafLabel(_selectedMoshaf, short: true),
                                style: TextStyle(
                                  color: p.accent,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_selectedMoshaf.surahTotal} surahs available',
                                style: TextStyle(
                                  color: p.subtext,
                                  fontSize: 12.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: p.bg,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: const StadiumBorder(),
                            ),
                            icon: const Icon(Icons.shuffle_rounded, size: 20),
                            label: const Text(
                              'Random Surah',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            onPressed: surahs.isEmpty
                                ? null
                                : () {
                                    HapticFeedback.mediumImpact();
                                    ctrl.startRandomSurahForQari(
                                      widget.reciter,
                                      moshaf: _selectedMoshaf,
                                    );
                                  },
                          ),
                        ),
                        if (surahs.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          IconButton.filledTonal(
                            style: IconButton.styleFrom(
                              backgroundColor: p.surfaceAlt,
                              foregroundColor: p.text,
                              fixedSize: const Size(46, 46),
                            ),
                            tooltip: 'Play from first surah',
                            icon: const Icon(Icons.play_arrow_rounded, size: 26),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              ctrl.playSurah(Track(
                                reciter: widget.reciter.id,
                                moshaf: _selectedMoshaf.id,
                                surah: surahs.first.id,
                              ));
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.reciter.moshaf.length > 1)
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: widget.reciter.moshaf.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final mo = widget.reciter.moshaf[i];
                      final sel = mo.id == _selectedMoshaf.id;
                      return ChoiceChip(
                        label: Text(ctrl.moshafLabel(mo, short: true)),
                        selected: sel,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedMoshaf = mo);
                        },
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: QariSearchField(
                  controller: _search,
                  hintText: 'Filter surahs (name, العربية, or number)...',
                  onChanged: () => setState(() {}),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
                  itemCount: surahs.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    thickness: 0.7,
                    indent: 68,
                    endIndent: 16,
                    color: p.borderSubtle,
                  ),
                  itemBuilder: (_, i) {
                    final s = surahs[i];
                    final tr = Track(
                      reciter: widget.reciter.id,
                      moshaf: _selectedMoshaf.id,
                      surah: s.id,
                    );
                    final isPlaying = ctrl.currentTrack == tr;
                    final frac = heard[s.id] ?? 0;
                    final isDl = ctrl.downloads.isDownloaded(tr);
                    final isDling = ctrl.downloads.isDownloading(tr);
                    final dlProg = ctrl.downloads.progressOf(tr);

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
                                fontSize: 14.5,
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
                        '${s.pagesLabel}${s.pagesLabel.isNotEmpty ? ' · ' : ''}${s.revelation}${frac >= 1 ? ' · Heard' : (frac > 0 ? ' · ${(frac * 100).round()}%' : '')}',
                        style: TextStyle(
                          color: frac >= 1 ? p.success : p.subtext,
                          fontSize: 11.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      trailing: isDling
                          ? SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                value: (dlProg != null && dlProg >= 0) ? dlProg : null,
                                strokeWidth: 2.2,
                                color: p.accent,
                              ),
                            )
                          : IconButton(
                              icon: Icon(
                                isDl
                                    ? Icons.download_done_rounded
                                    : Icons.download_outlined,
                                color: isDl ? p.success : p.muted,
                                size: 20,
                              ),
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                if (isDl) {
                                  ctrl.downloads.delete(tr);
                                } else {
                                  ctrl.downloads.download(
                                    tr,
                                    _selectedMoshaf.surahUrl(s.id),
                                  );
                                }
                              },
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
      },
    );
  }
}
