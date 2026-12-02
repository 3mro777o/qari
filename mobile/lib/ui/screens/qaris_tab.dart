import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';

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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search Qaris (English or العربية)...',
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
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: Text(st.showAll ? 'All Qaris' : 'Well-known'),
                  selected: st.showAll,
                  onSelected: (v) =>
                      ctrl.updateSettings(st.copyWith(showAll: v)),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: Icon(Icons.sort_rounded, size: 16, color: p.accent),
                  label: Text(st.sort == 'name'
                      ? 'A–Z'
                      : (st.sort == 'updated' ? 'Updated' : 'Popular')),
                  onPressed: () {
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
                  label: Text(st.rewaya == 0
                      ? 'All riwayat'
                      : ctrl.riwayahName(Moshaf(
                          id: 0,
                          name: '',
                          rewayaId: st.rewaya,
                          server: '',
                          surahTotal: 0,
                          moshafType: 0,
                          surahList: '',
                        ), short: true)),
                  onPressed: () => _pickRiwayah(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              itemCount: qaris.length,
              itemBuilder: (context, i) {
                final r = qaris[i];
                final fav = ctrl.store.favorites.contains(r.id);
                final mo = ctrl.bestMoshaf(r, rewaya: st.rewaya);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: ListTile(
                    title: Text(r.name,
                        style: TextStyle(
                            color: p.text, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      mo != null
                          ? '${ctrl.moshafLabel(mo, short: true)} · ${mo.surahTotal} surahs'
                          : '${r.moshaf.length} recordings',
                      style: TextStyle(color: p.subtext, fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: Icon(
                        fav ? Icons.star_rounded : Icons.star_border_rounded,
                        color: fav ? p.favorite : p.muted,
                      ),
                      onPressed: () => ctrl.toggleFavoriteQari(r.id),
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
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: opts.length,
          itemBuilder: (_, i) {
            final o = opts[i];
            final sel = widget.ctrl.store.settings.rewaya == o.id;
            return ListTile(
              title: Text(o.name,
                  style: TextStyle(
                      color: sel ? p.accent : p.text,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
              trailing: Text('${o.count}',
                  style: TextStyle(color: p.muted, fontSize: 12)),
              onTap: () {
                widget.ctrl.updateSettings(
                    widget.ctrl.store.settings.copyWith(rewaya: o.id));
                Navigator.pop(context);
              },
            );
          },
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
            actions: [
              IconButton(
                icon: Icon(
                  fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? p.favorite : p.subtext,
                ),
                onPressed: () => ctrl.toggleFavoriteQari(widget.reciter.id),
              ),
            ],
          ),
          body: Column(
            children: [
              if (widget.reciter.moshaf.length > 1)
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: widget.reciter.moshaf.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final mo = widget.reciter.moshaf[i];
                      final sel = mo.id == _selectedMoshaf.id;
                      return ChoiceChip(
                        label: Text(ctrl.moshafLabel(mo, short: true)),
                        selected: sel,
                        onSelected: (_) => setState(() => _selectedMoshaf = mo),
                      );
                    },
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Filter surahs (name, العربية, or number)...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: surahs.length,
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

                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: isPlaying ? p.surfaceAlt : p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: isPlaying ? p.accent : p.border),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: SizedBox(
                          width: 34,
                          child: Text(
                            s.id.toString().padLeft(3, '0'),
                            style: TextStyle(
                              color: isPlaying ? p.accent : p.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
                                ),
                              ),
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
                          '${s.pagesLabel}${s.pagesLabel.isNotEmpty ? ' · ' : ''}${s.revelation}${frac >= 1 ? ' · ✓' : (frac > 0 ? ' · ${(frac * 100).round()}%' : '')}',
                          style: TextStyle(color: p.subtext, fontSize: 11),
                        ),
                        trailing: isDling
                            ? SizedBox(
                                width: 28,
                                height: 28,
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
                        onTap: () => ctrl.playSurah(tr),
                      ),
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
