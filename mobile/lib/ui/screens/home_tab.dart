import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import '../widgets/design_system.dart';
import 'qaris_tab.dart';

class HomeTab extends StatelessWidget {
  final QariAppController ctrl;
  final QariPalette palette;
  final VoidCallback onOpenSettings;
  final ValueChanged<int>? onSelectTab;

  const HomeTab({
    super.key,
    required this.ctrl,
    required this.palette,
    required this.onOpenSettings,
    this.onSelectTab,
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

    final isEmptyHome = recent.isEmpty &&
        favQaris.isEmpty &&
        favRadios.isEmpty &&
        mostListened.isEmpty;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          toolbarHeight: 62,
          titleSpacing: 20,
          title: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: palette.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Qari',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              if (ctrl.isOffline) ...[
                const SizedBox(width: 10),
                QariTag(
                  label: 'Offline',
                  color: palette.warn,
                  icon: Icons.cloud_off_rounded,
                ),
              ],
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: palette.surface,
                  side: BorderSide(color: palette.borderSubtle),
                ),
                icon: Icon(Icons.tune_rounded, color: palette.text, size: 20),
                tooltip: 'Settings',
                onPressed: onOpenSettings,
              ),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 116),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Hero card: most recent surah or welcome prompt
              if (recent.isNotEmpty) ...[
                _heroContinueCard(context, recent.first),
                const SizedBox(height: 24),
              ] else if (isEmptyHome) ...[
                _welcomeHero(context),
                const SizedBox(height: 24),
              ],

              // Quick Random Recipes strip
              QariSectionHeader(
                title: 'Quick play',
                palette: palette,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ctrl.allRecipes.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final r = ctrl.allRecipes[i];
                    final active = ctrl.activeRecipe?.name == r.name;
                    return Material(
                      color: active ? palette.accent : palette.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          ctrl.startRecipe(r);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? palette.accent
                                  : palette.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                r.radio
                                    ? Icons.radio_rounded
                                    : Icons.shuffle_rounded,
                                size: 16,
                                color: active ? palette.bg : palette.accent,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                r.name,
                                style: TextStyle(
                                  color: active ? palette.bg : palette.text,
                                  fontSize: 13,
                                  fontWeight:
                                      active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // More Continue Listening items
              if (recent.length > 1) ...[
                const SizedBox(height: 28),
                QariSectionHeader(
                  title: 'Pick up where you left off',
                  palette: palette,
                  count: '${recent.length - 1}',
                ),
                const SizedBox(height: 12),
                QariSurfaceGroup(
                  palette: palette,
                  children: [
                    for (final p in recent.skip(1)) _continueRow(context, p),
                  ],
                ),
              ],

              // Favorite Qaris (horizontal avatars for fast scanning)
              if (favQaris.isNotEmpty) ...[
                const SizedBox(height: 28),
                QariSectionHeader(
                  title: 'Favorite Qaris',
                  palette: palette,
                  count: '${favQaris.length}',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 108,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: favQaris.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final r = favQaris[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openQari(context, r),
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.borderSubtle),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              QariAvatar(
                                name: r.name,
                                palette: palette,
                                size: 46,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                r.name,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // Favorite Radios
              if (favRadios.isNotEmpty) ...[
                const SizedBox(height: 28),
                QariSectionHeader(
                  title: 'Favorite radio',
                  palette: palette,
                  count: '${favRadios.length}',
                ),
                const SizedBox(height: 12),
                QariSurfaceGroup(
                  palette: palette,
                  children: [
                    for (final st in favRadios)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: palette.live.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.radio_rounded,
                            color: palette.live,
                            size: 19,
                          ),
                        ),
                        title: Text(
                          st.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Live stream',
                          style: TextStyle(color: palette.live, fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.star_rounded,
                            color: palette.favorite,
                            size: 20,
                          ),
                          onPressed: () => ctrl.toggleFavoriteRadio(st.id),
                        ),
                        onTap: () => ctrl.playRadio(st),
                      ),
                  ],
                ),
              ],

              // Most Listened
              if (mostListened.isNotEmpty) ...[
                const SizedBox(height: 28),
                QariSectionHeader(
                  title: 'Most listened',
                  palette: palette,
                ),
                const SizedBox(height: 12),
                QariSurfaceGroup(
                  palette: palette,
                  children: [
                    for (final item in mostListened)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        leading: QariAvatar(
                          name: item.rec!.name,
                          palette: palette,
                          size: 40,
                        ),
                        title: Text(
                          item.rec!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${item.count} ${item.count == 1 ? 'session' : 'sessions'}',
                          style: TextStyle(
                            color: palette.subtext,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: palette.muted,
                          size: 20,
                        ),
                        onTap: () => _openQari(context, item.rec!),
                      ),
                  ],
                ),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _heroContinueCard(BuildContext context, TrackProgress p) {
    final cat = ctrl.catalog!;
    final rec = cat.reciter(p.track.reciter);
    final surah = cat.surah(p.track.surah);
    final pct = (p.fraction * 100).round();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.accent.withValues(alpha: 0.16),
            palette.surfaceAlt,
            palette.surface,
          ],
        ),
        border: Border.all(color: palette.accent.withValues(alpha: 0.32)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () {
          HapticFeedback.lightImpact();
          ctrl.playSurah(p.track);
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  QariTag(
                    label: 'Continue listening',
                    color: palette.accent,
                    icon: Icons.play_circle_outline_rounded,
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, color: palette.muted, size: 18),
                    onPressed: () => ctrl.forgetProgress(p.track),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SurahNumberBadge(
                    number: p.track.surah,
                    palette: palette,
                    active: true,
                    size: 48,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surah?.name ?? 'Surah ${p.track.surah}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rec?.name ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: palette.subtext, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: palette.bg,
                      size: 28,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: p.fraction,
                        minHeight: 4,
                        backgroundColor: palette.borderSubtle,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$pct%',
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcomeHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.accent.withValues(alpha: 0.14),
            palette.surface,
          ],
        ),
        border: Border.all(color: palette.accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Peaceful Quran listening',
            style: TextStyle(
              color: palette.text,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Stream reciters, save surahs for offline listening, or start a random session below.',
            style: TextStyle(
              color: palette.subtext,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.shuffle_rounded, size: 18),
                  label: const Text('Play random'),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    if (ctrl.allRecipes.isNotEmpty) {
                      ctrl.startRecipe(ctrl.allRecipes.first);
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => onSelectTab?.call(1),
                  child: const Text('Browse Qaris'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _continueRow(BuildContext context, TrackProgress p) {
    final cat = ctrl.catalog!;
    final rec = cat.reciter(p.track.reciter);
    final surah = cat.surahName(p.track.surah);
    final pct = (p.fraction * 100).round();

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: SurahNumberBadge(
        number: p.track.surah,
        palette: palette,
        size: 38,
      ),
      title: Text(
        surah,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: palette.text,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            '${rec?.name ?? ''} · $pct%',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.subtext,
              fontSize: 12,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: p.fraction,
              minHeight: 2.5,
              backgroundColor: palette.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
            ),
          ),
        ],
      ),
      trailing: IconButton(
        icon: Icon(Icons.close_rounded, color: palette.muted, size: 18),
        onPressed: () => ctrl.forgetProgress(p.track),
      ),
      onTap: () => ctrl.playSurah(p.track),
    );
  }

  void _openQari(BuildContext context, ReciterEntry r) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => QariDetailScreen(
          ctrl: ctrl,
          palette: palette,
          reciter: r,
        ),
      ),
    );
  }
}
