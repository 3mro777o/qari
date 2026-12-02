import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import 'qaris_tab.dart';

class HomeTab extends StatelessWidget {
  final QariAppController ctrl;
  final QariPalette palette;
  final VoidCallback onOpenSettings;

  const HomeTab({
    super.key,
    required this.ctrl,
    required this.palette,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final cat = ctrl.catalog;
    if (cat == null) return const SizedBox.shrink();

    final recent = ctrl.store.recentProgress().take(8).toList();
    final favQaris = ctrl.store.favorites
        .map((id) => cat.reciter(id))
        .whereType<ReciterEntry>()
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final favRadios = ctrl.store.favRadios
        .map((id) => cat.radio(id))
        .whereType<RadioStation>()
        .toList();
    final mostListened = (ctrl.store.plays.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .map((e) => (rec: cat.reciter(e.key), count: e.value))
        .where((e) => e.rec != null)
        .take(6)
        .toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          title: Row(
            children: [
              Text('Qari', style: TextStyle(color: palette.accent, fontWeight: FontWeight.w800)),
              if (ctrl.isOffline) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: palette.warn.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('Offline', style: TextStyle(color: palette.warn, fontSize: 11)),
                ),
              ],
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.settings_outlined, color: palette.subtext),
              onPressed: onOpenSettings,
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Quick Random Recipes
              _sectionHeader('Random Play'),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ctrl.allRecipes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final r = ctrl.allRecipes[i];
                    final active = ctrl.activeRecipe?.name == r.name;
                    return ActionChip(
                      avatar: Icon(
                        r.radio ? Icons.radio_rounded : Icons.shuffle_rounded,
                        size: 16,
                        color: active ? palette.bg : palette.accent,
                      ),
                      backgroundColor: active ? palette.accent : palette.surface,
                      label: Text(
                        r.name,
                        style: TextStyle(
                          color: active ? palette.bg : palette.text,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      onPressed: () => ctrl.startRecipe(r),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Continue Listening
              if (recent.isNotEmpty) ...[
                _sectionHeader('Continue Listening'),
                const SizedBox(height: 8),
                for (final p in recent) _continueTile(context, p),
                const SizedBox(height: 18),
              ],

              // Favorites (Qaris + Radios)
              if (favQaris.isNotEmpty || favRadios.isNotEmpty) ...[
                _sectionHeader('Favorites'),
                const SizedBox(height: 8),
                for (final r in favQaris)
                  _cardTile(
                    leading: Icon(Icons.star_rounded, color: palette.favorite),
                    title: r.name,
                    subtitle: '${r.moshaf.length} recording${r.moshaf.length == 1 ? '' : 's'}',
                    trailing: IconButton(
                      icon: Icon(Icons.star_rounded, color: palette.favorite, size: 20),
                      onPressed: () => ctrl.toggleFavoriteQari(r.id),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => QariDetailScreen(
                          ctrl: ctrl,
                          palette: palette,
                          reciter: r,
                        ),
                      ),
                    ),
                  ),
                for (final st in favRadios)
                  _cardTile(
                    leading: Icon(Icons.radio_rounded, color: palette.live),
                    title: st.name,
                    subtitle: 'Live Radio',
                    trailing: IconButton(
                      icon: Icon(Icons.star_rounded, color: palette.favorite, size: 20),
                      onPressed: () => ctrl.toggleFavoriteRadio(st.id),
                    ),
                    onTap: () => ctrl.playRadio(st),
                  ),
                const SizedBox(height: 18),
              ],

              // Most Listened
              if (mostListened.isNotEmpty) ...[
                _sectionHeader('Most Listened'),
                const SizedBox(height: 8),
                for (final item in mostListened)
                  _cardTile(
                    leading: Icon(Icons.headphones_rounded, color: palette.accent2),
                    title: item.rec!.name,
                    subtitle: '${item.count} play${item.count == 1 ? '' : 's'}',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => QariDetailScreen(
                          ctrl: ctrl,
                          palette: palette,
                          reciter: item.rec!,
                        ),
                      ),
                    ),
                  ),
              ],

              if (recent.isEmpty && favQaris.isEmpty && favRadios.isEmpty && mostListened.isEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome to Qari',
                          style: TextStyle(
                              color: palette.accent,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(
                        'Pick a random recipe above, or explore Qaris, Surahs, and Live Radio from the tabs below. Your progress, favorites, and offline downloads stay right here.',
                        style: TextStyle(color: palette.subtext, height: 1.4),
                      ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) => Text(
        title.toUpperCase(),
        style: TextStyle(
          color: palette.subtext,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      );

  Widget _continueTile(BuildContext context, TrackProgress p) {
    final cat = ctrl.catalog!;
    final rec = cat.reciter(p.track.reciter);
    final surah = cat.surahName(p.track.surah);
    final pct = (p.fraction * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: palette.accent.withValues(alpha: 0.16),
          child: Text(
            '${p.track.surah}',
            style: TextStyle(
                color: palette.accent, fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        title: Text(surah,
            style: TextStyle(color: palette.text, fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${rec?.name ?? ''} · $pct%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: palette.subtext, fontSize: 12)),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: p.fraction,
              minHeight: 3,
              borderRadius: BorderRadius.circular(2),
              backgroundColor: palette.border.withValues(alpha: 0.4),
              valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(Icons.close_rounded, color: palette.muted, size: 18),
          onPressed: () => ctrl.forgetProgress(p.track),
        ),
        onTap: () => ctrl.playSurah(p.track),
      ),
    );
  }

  Widget _cardTile({
    required Widget leading,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.border),
        ),
        child: ListTile(
          leading: leading,
          title: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.text, fontWeight: FontWeight.w600)),
          subtitle: Text(subtitle,
              style: TextStyle(color: palette.subtext, fontSize: 12)),
          trailing: trailing,
          onTap: onTap,
        ),
      );
}
