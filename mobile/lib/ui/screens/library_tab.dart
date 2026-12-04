import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';

class LibraryTab extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const LibraryTab({super.key, required this.ctrl, required this.palette});

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  int _section = 0; // 0 = Downloads, 1 = History, 2 = Random Recipes

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final dlCount = widget.ctrl.downloads.completed.length;
    final histCount = widget.ctrl.store.history.length;
    final subtitle = switch (_section) {
      0 => '$dlCount saved offline',
      1 => '$histCount recent sessions',
      _ => '${widget.ctrl.allRecipes.length} random recipes',
    };

    return SafeArea(
      child: Column(
        children: [
          QariPageHeader(
            title: 'Library',
            subtitle: subtitle,
            palette: p,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.download_done_rounded, size: 17),
                    label: Text('Offline'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.history_rounded, size: 17),
                    label: Text('History'),
                  ),
                  ButtonSegment(
                    value: 2,
                    icon: Icon(Icons.shuffle_rounded, size: 17),
                    label: Text('Random'),
                  ),
                ],
                selected: {_section},
                onSelectionChanged: (s) {
                  HapticFeedback.selectionClick();
                  setState(() => _section = s.first);
                },
              ),
            ),
          ),
          Expanded(
            child: switch (_section) {
              0 => _buildDownloads(p),
              1 => _buildHistory(p),
              _ => _buildRecipes(context, p),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDownloads(QariPalette p) {
    final ctrl = widget.ctrl;
    final active = ctrl.downloads.active.values.toList();
    final completed = ctrl.downloads.completed.values.toList()
      ..sort((a, b) {
        final r = a.track.reciter.compareTo(b.track.reciter);
        return r != 0 ? r : a.track.surah.compareTo(b.track.surah);
      });

    if (active.isEmpty && completed.isEmpty) {
      return QariEmptyState(
        icon: Icons.download_for_offline_outlined,
        title: 'No offline surahs yet',
        message: 'Tap the download icon next to any surah to listen without an internet connection.',
        palette: p,
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 116),
      children: [
        if (active.isNotEmpty) ...[
          QariSectionHeader(
            title: 'Downloading',
            palette: p,
            count: '${active.length}',
          ),
          const SizedBox(height: 10),
          QariSurfaceGroup(
            palette: p,
            children: [
              for (final t in active)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: SurahNumberBadge(
                    number: t.track.surah,
                    palette: p,
                    active: true,
                    size: 38,
                  ),
                  title: Text(
                    ctrl.catalog?.surahName(t.track.surah) ?? 'Surah ${t.track.surah}',
                    style: TextStyle(
                      color: p.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: t.progress >= 0 ? t.progress : null,
                        minHeight: 3,
                        color: p.accent,
                        backgroundColor: p.borderSubtle,
                      ),
                    ),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.close_rounded, color: p.live, size: 20),
                    onPressed: () => ctrl.downloads.cancel(t.track),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        if (completed.isNotEmpty) ...[
          QariSectionHeader(
            title: 'Saved surahs',
            palette: p,
            count: '${completed.length}',
          ),
          const SizedBox(height: 10),
          QariSurfaceGroup(
            palette: p,
            children: [
              for (final item in completed)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: SurahNumberBadge(
                    number: item.track.surah,
                    palette: p,
                    active: ctrl.currentTrack == item.track,
                    size: 38,
                  ),
                  title: Text(
                    ctrl.catalog?.surahName(item.track.surah) ??
                        'Surah ${item.track.surah}',
                    style: TextStyle(
                      color: ctrl.currentTrack == item.track ? p.accent : p.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    '${ctrl.catalog?.reciter(item.track.reciter)?.name ?? 'Qari #${item.track.reciter}'} · ${(item.bytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.subtext,
                      fontSize: 12,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: p.muted, size: 20),
                    onPressed: () => ctrl.downloads.delete(item.track),
                  ),
                  onTap: () => ctrl.playSurah(item.track),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildHistory(QariPalette p) {
    final ctrl = widget.ctrl;
    final items = ctrl.store.history.reversed.toList();
    if (items.isEmpty) {
      return QariEmptyState(
        icon: Icons.history_rounded,
        title: 'No listening history yet',
        message: 'Recitations and radio streams you play will appear here by day.',
        palette: p,
      );
    }

    String dayLabel(DateTime dt) {
      final local = dt.toLocal();
      final now = DateTime.now();
      if (local.year == now.year &&
          local.month == now.month &&
          local.day == now.day) {
        return 'Today';
      }
      final y = now.subtract(const Duration(days: 1));
      if (local.year == y.year && local.month == y.month && local.day == y.day) {
        return 'Yesterday';
      }
      return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    }

    final grouped = <(String, List<(int, HistoryEntry)>)>[];
    for (var i = 0; i < items.length; i++) {
      final e = items[i];
      final d = dayLabel(e.time);
      if (grouped.isEmpty || grouped.last.$1 != d) {
        grouped.add((d, [(i, e)]));
      } else {
        grouped.last.$2.add((i, e));
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 116),
      children: [
        for (final group in grouped) ...[
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 10),
            child: QariSectionHeader(
              title: group.$1,
              palette: p,
              count: '${group.$2.length}',
            ),
          ),
          QariSurfaceGroup(
            palette: p,
            margin: const EdgeInsets.only(bottom: 12),
            children: [
              for (final pair in group.$2) _historyRow(p, pair.$1, pair.$2),
            ],
          ),
        ],
      ],
    );
  }

  Widget _historyRow(QariPalette p, int index, HistoryEntry e) {
    final ctrl = widget.ctrl;
    final title = e.isRadio
        ? (ctrl.catalog?.radio(e.radio)?.name ?? 'Radio #${e.radio}')
        : (ctrl.catalog?.surahName(e.track.surah) ?? 'Surah ${e.track.surah}');
    final sub = e.isRadio
        ? 'Live radio${e.recipe.isNotEmpty ? ' · ${e.recipe}' : ''}'
        : '${ctrl.catalog?.reciter(e.track.reciter)?.name ?? ''}${e.recipe.isNotEmpty ? ' · ${e.recipe}' : ''}';

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: e.isRadio
          ? Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.live.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.radio_rounded, color: p.live, size: 18),
            )
          : SurahNumberBadge(
              number: e.track.surah,
              palette: p,
              size: 36,
            ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(
        sub,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: p.subtext, fontSize: 12),
      ),
      trailing: IconButton(
        icon: Icon(Icons.close_rounded, color: p.muted, size: 18),
        onPressed: () => ctrl.deleteHistoryAt(index),
      ),
      onTap: () {
        if (e.isRadio) {
          final st = ctrl.catalog?.radio(e.radio);
          if (st != null) ctrl.playRadio(st);
        } else {
          ctrl.playSurah(e.track);
        }
      },
    );
  }

  Widget _buildRecipes(BuildContext context, QariPalette p) {
    final ctrl = widget.ctrl;
    final all = ctrl.allRecipes;
    final builtinCount = builtinRecipes.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 116),
      children: [
        // Quick action: lock one surah and shuffle Qaris
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                p.accent.withValues(alpha: 0.22),
                p.surface,
              ],
            ),
            border: Border.all(color: p.accent.withValues(alpha: 0.35)),
          ),
          child: Material(
            type: MaterialType.transparency,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.accent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.shuffle_rounded, color: p.bg, size: 22),
              ),
              title: Text(
                'Random Qari for a Surah',
                style: TextStyle(
                  color: p.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              subtitle: Text(
                'Pick one surah — only the reciter changes on Next',
                style: TextStyle(color: p.subtext, fontSize: 12),
              ),
              trailing: Icon(Icons.chevron_right_rounded, color: p.accent),
              onTap: () => _pickSurahForRandomQari(context, p),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: Icon(Icons.add_rounded, color: p.accent),
            label: const Text('New custom recipe'),
            onPressed: () => _newRecipeSheet(context, p),
          ),
        ),
        const SizedBox(height: 16),
        QariSurfaceGroup(
          palette: p,
          children: [
            for (var i = 0; i < all.length; i++)
              ListTile(
                tileColor: ctrl.activeRecipe?.name == all[i].name
                    ? p.accentSoft
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (all[i].radio ? p.live : p.accent)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    all[i].radio ? Icons.radio_rounded : Icons.shuffle_rounded,
                    color: all[i].radio ? p.live : p.accent,
                    size: 19,
                  ),
                ),
                title: Text(
                  all[i].name,
                  style: TextStyle(
                    color: ctrl.activeRecipe?.name == all[i].name
                        ? p.accent
                        : p.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                  ),
                ),
                subtitle: Text(
                  i < builtinCount ? 'Built-in recipe' : 'Custom recipe',
                  style: TextStyle(color: p.subtext, fontSize: 12),
                ),
                trailing: i >= builtinCount
                    ? IconButton(
                        icon: Icon(Icons.delete_outline_rounded, color: p.muted),
                        onPressed: () => ctrl.deleteCustomRecipe(all[i].name),
                      )
                    : Icon(Icons.play_arrow_rounded, color: p.accent),
                onTap: () {
                  HapticFeedback.lightImpact();
                  ctrl.startRecipe(all[i]);
                },
              ),
          ],
        ),
      ],
    );
  }

  void _pickSurahForRandomQari(BuildContext context, QariPalette p) {
    final search = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) {
          final surahs = widget.ctrl.filteredSurahs(search.text);
          return DraggableScrollableSheet(
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            expand: false,
            builder: (context, scroll) => Column(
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
                  'Pick a Surah · Random Qari',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: QariSearchField(
                    controller: search,
                    hintText: 'Search surah (Al-Kahf, الكهف, 18)...',
                    onChanged: () => setModalState(() {}),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: surahs.length,
                    separatorBuilder: (_, _) => Divider(
                      height: 1,
                      thickness: 0.6,
                      indent: 64,
                      endIndent: 16,
                      color: p.borderSubtle,
                    ),
                    itemBuilder: (_, i) {
                      final s = surahs[i];
                      return ListTile(
                        leading: SurahNumberBadge(
                          number: s.id,
                          palette: p,
                          size: 36,
                        ),
                        title: Text(
                          s.name,
                          style: TextStyle(
                            color: p.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: s.arabic.isNotEmpty
                            ? Text(
                                s.arabic,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(color: p.accent2, fontSize: 13),
                              )
                            : null,
                        trailing: Icon(Icons.shuffle_rounded, color: p.accent, size: 20),
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          widget.ctrl.startRandomQariForSurah(s.id);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(search.dispose);
  }

  void _newRecipeSheet(BuildContext context, QariPalette p) {
    final nameCtrl = TextEditingController();
    var qarisMode = ''; // "", "fav"
    var knownOnly = true;
    var style = 0; // 0 any, 1 murattal, 2 mujawwad, 3 teaching
    var surahSet = 0; // 0 all, 1 juz amma, 2 juz 29-30, 3 daily, 4 single surah
    var singleSurah = 18; // Al-Kahf default when surahSet == 4

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'New random recipe',
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(hintText: 'Recipe name'),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All Qaris'),
                    selected: qarisMode == '',
                    onSelected: (_) => setState(() => qarisMode = ''),
                  ),
                  ChoiceChip(
                    label: const Text('Favorites only'),
                    selected: qarisMode == 'fav',
                    onSelected: (_) => setState(() => qarisMode = 'fav'),
                  ),
                  FilterChip(
                    label: const Text('Well-known'),
                    selected: knownOnly,
                    onSelected: (v) => setState(() => knownOnly = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in [
                    (0, 'Any style'),
                    (1, 'Murattal'),
                    (2, 'Mujawwad'),
                    (3, 'Teaching'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: style == entry.$1,
                      onSelected: (_) => setState(() => style = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in [
                    (0, 'All 114'),
                    (1, 'Juz Amma'),
                    (2, 'Juz 29–30'),
                    (3, 'Daily'),
                    (4, 'One surah'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: surahSet == entry.$1,
                      onSelected: (_) => setState(() => surahSet = entry.$1),
                    ),
                ],
              ),
              if (surahSet == 4) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: singleSurah,
                  dropdownColor: p.surfaceAlt,
                  decoration: const InputDecoration(
                    labelText: 'Surah (changes Qari only)',
                    isDense: true,
                  ),
                  items: [
                    for (final s in widget.ctrl.catalog?.surahs ?? const <SurahEntry>[])
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.id}. ${s.name}'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => singleSurah = v);
                  },
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    final surahs = switch (surahSet) {
                      1 => [for (var i = 78; i <= 114; i++) i],
                      2 => [for (var i = 67; i <= 114; i++) i],
                      3 => dailySurahs,
                      4 => [singleSurah],
                      _ => const <int>[],
                    };
                    widget.ctrl.addCustomRecipe(Recipe(
                      name: name,
                      qaris: qarisMode,
                      known: knownOnly && qarisMode.isEmpty,
                      styles: style > 0 ? [style] : const [],
                      surahs: surahs,
                    ));
                    Navigator.pop(context);
                  },
                  child: const Text('Save recipe'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
