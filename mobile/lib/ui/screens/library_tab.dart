import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';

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
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.download_done_rounded, size: 18),
                    label: Text('Downloads')),
                ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.history_rounded, size: 18),
                    label: Text('History')),
                ButtonSegment(
                    value: 2,
                    icon: Icon(Icons.shuffle_rounded, size: 18),
                    label: Text('Random')),
              ],
              selected: {_section},
              onSelectionChanged: (s) => setState(() => _section = s.first),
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
      return Center(
        child: Text(
          'No offline downloads yet.\nTap the download icon on any surah.',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.muted),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        for (final t in active)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.accent),
            ),
            child: ListTile(
              title: Text(
                '${t.track.surah.toString().padLeft(3, '0')} · ${ctrl.catalog?.surahName(t.track.surah) ?? ''}',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
              ),
              subtitle: LinearProgressIndicator(
                value: t.progress >= 0 ? t.progress : null,
                color: p.accent,
              ),
              trailing: IconButton(
                icon: Icon(Icons.close_rounded, color: p.live),
                onPressed: () => ctrl.downloads.cancel(t.track),
              ),
            ),
          ),
        for (final item in completed)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: ListTile(
              leading: Icon(Icons.offline_pin_rounded, color: p.success),
              title: Text(
                '${item.track.surah.toString().padLeft(3, '0')} · ${ctrl.catalog?.surahName(item.track.surah) ?? 'Surah ${item.track.surah}'}',
                style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${ctrl.catalog?.reciter(item.track.reciter)?.name ?? 'Qari #${item.track.reciter}'} · ${(item.bytes / (1024 * 1024)).toStringAsFixed(1)} MB',
                style: TextStyle(color: p.subtext, fontSize: 12),
              ),
              trailing: IconButton(
                icon: Icon(Icons.delete_outline_rounded, color: p.muted),
                onPressed: () => ctrl.downloads.delete(item.track),
              ),
              onTap: () => ctrl.playSurah(item.track),
            ),
          ),
      ],
    );
  }

  Widget _buildHistory(QariPalette p) {
    final ctrl = widget.ctrl;
    final items = ctrl.store.history.reversed.toList();
    if (items.isEmpty) {
      return Center(
        child: Text('No listening history yet.', style: TextStyle(color: p.muted)),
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

    String? lastDay;
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final e = items[i];
      final d = dayLabel(e.time);
      if (d != lastDay) {
        lastDay = d;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
          child: Text(d.toUpperCase(),
              style: TextStyle(
                  color: p.subtext,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
        ));
      }
      final title = e.isRadio
          ? (ctrl.catalog?.radio(e.radio)?.name ?? 'Radio #${e.radio}')
          : '${e.track.surah.toString().padLeft(3, '0')} · ${ctrl.catalog?.surahName(e.track.surah) ?? ''}';
      final sub = e.isRadio
          ? 'Live Radio${e.recipe.isNotEmpty ? ' · ${e.recipe}' : ''}'
          : '${ctrl.catalog?.reciter(e.track.reciter)?.name ?? ''}${e.recipe.isNotEmpty ? ' · ${e.recipe}' : ''}';

      children.add(Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: ListTile(
          dense: true,
          leading: Icon(
            e.isRadio ? Icons.radio_rounded : Icons.history_rounded,
            color: e.isRadio ? p.live : p.accent2,
            size: 20,
          ),
          title: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
          subtitle: Text(sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.subtext, fontSize: 12)),
          trailing: IconButton(
            icon: Icon(Icons.close_rounded, color: p.muted, size: 18),
            onPressed: () => ctrl.deleteHistoryAt(i),
          ),
          onTap: () {
            if (e.isRadio) {
              final st = ctrl.catalog?.radio(e.radio);
              if (st != null) ctrl.playRadio(st);
            } else {
              ctrl.playSurah(e.track);
            }
          },
        ),
      ));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: children,
    );
  }

  Widget _buildRecipes(BuildContext context, QariPalette p) {
    final ctrl = widget.ctrl;
    final all = ctrl.allRecipes;
    final builtinCount = builtinRecipes.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.add_rounded),
          label: const Text('New Custom Recipe'),
          onPressed: () => _newRecipeSheet(context, p),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < all.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: ctrl.activeRecipe?.name == all[i].name
                  ? p.surfaceAlt
                  : p.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: ctrl.activeRecipe?.name == all[i].name
                      ? p.accent
                      : p.border),
            ),
            child: ListTile(
              leading: Icon(
                all[i].radio ? Icons.radio_rounded : Icons.shuffle_rounded,
                color: p.accent,
              ),
              title: Text(all[i].name,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
              subtitle: Text(
                i < builtinCount ? 'Built-in' : 'Custom recipe',
                style: TextStyle(color: p.subtext, fontSize: 12),
              ),
              trailing: i >= builtinCount
                  ? IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: p.muted),
                      onPressed: () => ctrl.deleteCustomRecipe(all[i].name),
                    )
                  : Icon(Icons.play_arrow_rounded, color: p.accent),
              onTap: () => ctrl.startRecipe(all[i]),
            ),
          ),
      ],
    );
  }

  void _newRecipeSheet(BuildContext context, QariPalette p) {
    final nameCtrl = TextEditingController();
    var qarisMode = ''; // "", "fav"
    var knownOnly = true;
    var style = 0; // 0 any, 1 murattal, 2 mujawwad, 3 teaching
    var surahSet = 0; // 0 all, 1 juz amma, 2 juz 29-30, 3 daily

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.surface,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New Random Recipe',
                  style: TextStyle(
                      color: p.text, fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(hintText: 'Recipe name'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All Qaris'),
                    selected: qarisMode == '',
                    onSelected: (_) => setState(() => qarisMode = ''),
                  ),
                  ChoiceChip(
                    label: const Text('Favorites Only'),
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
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
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in [
                    (0, 'All 114'),
                    (1, 'Juz Amma'),
                    (2, 'Juz 29–30'),
                    (3, 'Daily'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: surahSet == entry.$1,
                      onSelected: (_) => setState(() => surahSet = entry.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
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
                  child: const Text('Save Recipe'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
