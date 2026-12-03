import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';
import 'design_system.dart';

String formatTime(Duration d) {
  final total = d.inSeconds.clamp(0, 86400);
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '$m:${s.toString().padLeft(2, '0')}';
}

class MiniPlayerBar extends StatelessWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const MiniPlayerBar({super.key, required this.ctrl, required this.palette});

  @override
  Widget build(BuildContext context) {
    if (!ctrl.hasPlayback) return const SizedBox.shrink();
    final tr = ctrl.currentTrack;
    final radio = ctrl.currentRadio;
    final cat = ctrl.catalog;
    final title = radio != null
        ? radio.name
        : (cat?.surahName(tr!.surah) ?? 'Surah ${tr!.surah}');
    final subtitle = radio != null
        ? 'Live radio'
        : (cat?.reciter(tr!.reciter)?.name ?? '');

    final frac = (ctrl.duration.inMilliseconds > 0 && radio == null)
        ? (ctrl.position.inMilliseconds / ctrl.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    final accentColor = radio != null ? palette.live : palette.accent;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          backgroundColor: palette.bg,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (_) => FullPlayerSheet(ctrl: ctrl, palette: palette),
        );
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accentColor.withValues(alpha: 0.28)),
          boxShadow: [
            BoxShadow(
              color: palette.bg.withValues(alpha: 0.55),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
              child: Row(
                children: [
                  if (radio != null)
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.live.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.radio_rounded, color: palette.live, size: 20),
                    )
                  else
                    SurahNumberBadge(
                      number: tr!.surah,
                      palette: palette,
                      active: true,
                      size: 40,
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ctrl.repeater != null
                              ? ctrl.repeater!.statusLabel
                              : (ctrl.activeRecipe != null
                                  ? '${ctrl.activeRecipe!.name} · $subtitle'
                                  : subtitle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ctrl.repeater != null
                                ? palette.accent2
                                : (radio != null ? palette.live : palette.subtext),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (ctrl.buffering)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: accentColor,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: Icon(
                        ctrl.playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: accentColor,
                        size: 30,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ctrl.togglePlayPause();
                      },
                    ),
                  IconButton(
                    icon: Icon(Icons.skip_next_rounded, color: palette.text, size: 24),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      ctrl.nextTrack();
                    },
                  ),
                ],
              ),
            ),
            if (radio == null)
              LinearProgressIndicator(
                value: frac,
                minHeight: 2.5,
                backgroundColor: palette.borderSubtle,
                valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
              ),
          ],
        ),
      ),
    );
  }
}

class FullPlayerSheet extends StatelessWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const FullPlayerSheet({super.key, required this.ctrl, required this.palette});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final tr = ctrl.currentTrack;
        final radio = ctrl.currentRadio;
        final cat = ctrl.catalog;
        final rec = tr != null ? cat?.reciter(tr.reciter) : null;
        final mo = tr != null ? ctrl.findMoshaf(rec, tr.moshaf) : null;
        final surah = tr != null ? cat?.surah(tr.surah) : null;

        final isDownloaded = tr != null && ctrl.downloads.isDownloaded(tr);
        final isDownloading = tr != null && ctrl.downloads.isDownloading(tr);
        final dlProg = tr != null ? ctrl.downloads.progressOf(tr) : null;

        final maxMs = ctrl.duration.inMilliseconds.toDouble();
        final posMs = ctrl.position.inMilliseconds
            .toDouble()
            .clamp(0.0, maxMs > 0 ? maxMs : 1.0);

        final glowColor = radio != null ? palette.live : palette.accent;
        final speedLabel =
            '${ctrl.store.settings.speed.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}x';

        return DraggableScrollableSheet(
          initialChildSize: 0.92,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (context, scroll) => Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.36, 1.0],
                colors: [
                  glowColor.withValues(alpha: 0.12),
                  palette.bg,
                  palette.bg,
                ],
              ),
            ),
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.border.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Context badges
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    if (radio != null)
                      QariTag(
                        label: 'Live radio',
                        color: palette.live,
                        icon: Icons.radio_rounded,
                      )
                    else if (mo != null)
                      QariTag(
                        label: ctrl.moshafLabel(mo, short: true),
                        color: palette.accent2,
                      ),
                    if (ctrl.activeRecipe != null)
                      QariTag(
                        label: ctrl.activeRecipe!.name,
                        color: palette.accent,
                        icon: Icons.shuffle_rounded,
                      ),
                    if (isDownloaded)
                      QariTag(
                        label: 'Offline',
                        color: palette.success,
                        icon: Icons.offline_pin_rounded,
                      ),
                    if (ctrl.sleepUntil != null)
                      QariTag(
                        label:
                            'Sleep ${ctrl.sleepUntil!.difference(DateTime.now()).inMinutes.clamp(0, 999)}m',
                        color: palette.warn,
                        icon: Icons.bedtime_rounded,
                      ),
                  ],
                ),
                const SizedBox(height: 22),

                // Centerpiece Mihrab Artwork
                MihrabArtwork(
                  palette: palette,
                  isLive: radio != null,
                  centerPrimary: radio != null
                      ? ''
                      : (surah != null && surah.arabic.isNotEmpty
                          ? surah.arabic
                          : (surah?.name ?? 'Surah ${tr!.surah}')),
                  centerSecondary: radio != null
                      ? null
                      : (ctrl.currentAyahNumber > 0
                          ? 'Ayah ${ctrl.currentAyahNumber} / ${ctrl.totalAyahsInCurrent}'
                          : 'Surah ${tr!.surah.toString().padLeft(3, '0')}'),
                ),
                const SizedBox(height: 24),

                // Title & Qari
                Text(
                  radio != null
                      ? radio.name
                      : (surah?.name ?? 'Surah ${tr!.surah}'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  radio != null ? 'mp3quran.net' : (rec?.name ?? ''),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.subtext,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 24),

                // Scrubber
                if (radio == null) ...[
                  Slider(
                    value: posMs,
                    min: 0,
                    max: maxMs > 0 ? maxMs : 1.0,
                    onChanged: maxMs > 0
                        ? (v) => ctrl.seek(Duration(milliseconds: v.round()))
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          formatTime(ctrl.position),
                          style: TextStyle(
                            color: palette.subtext,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          formatTime(ctrl.duration),
                          style: TextStyle(
                            color: palette.subtext,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else
                  const SizedBox(height: 8),

                // Primary Transport Controls (Thumb Zone)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      iconSize: 30,
                      color: palette.text,
                      icon: const Icon(Icons.skip_previous_rounded),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ctrl.prevTrack();
                      },
                    ),
                    if (radio == null)
                      IconButton(
                        iconSize: 28,
                        color: palette.subtext,
                        icon: const Icon(Icons.replay_10_rounded),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ctrl.seekBy(const Duration(seconds: -10));
                        },
                      ),
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: glowColor,
                        boxShadow: [
                          BoxShadow(
                            color: glowColor.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () {
                            HapticFeedback.mediumImpact();
                            ctrl.togglePlayPause();
                          },
                          child: Center(
                            child: ctrl.buffering
                                ? SizedBox(
                                    width: 28,
                                    height: 28,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.6,
                                      color: palette.bg,
                                    ),
                                  )
                                : Icon(
                                    ctrl.playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: palette.bg,
                                    size: 36,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    if (radio == null)
                      IconButton(
                        iconSize: 28,
                        color: palette.subtext,
                        icon: const Icon(Icons.forward_10_rounded),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          ctrl.seekBy(const Duration(seconds: 10));
                        },
                      ),
                    IconButton(
                      iconSize: 30,
                      color: palette.text,
                      icon: const Icon(Icons.skip_next_rounded),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        ctrl.nextTrack();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Unified Quick Controls Dock
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (radio == null)
                        _dockAction(
                          icon: Icons.speed_rounded,
                          label: speedLabel,
                          color: ctrl.store.settings.speed != 1.0
                              ? palette.accent
                              : palette.subtext,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            const speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
                            final i = speeds.indexWhere(
                              (s) => (s - ctrl.store.settings.speed).abs() < 0.05,
                            );
                            final next = speeds[(i + 1) % speeds.length];
                            ctrl.updateSettings(
                              ctrl.store.settings.copyWith(speed: next),
                            );
                          },
                        ),
                      if (radio == null)
                        _dockAction(
                          icon: ctrl.store.settings.repeat == 'one'
                              ? Icons.repeat_one_rounded
                              : (ctrl.store.settings.repeat == 'next'
                                  ? Icons.repeat_rounded
                                  : Icons.stop_circle_outlined),
                          label: ctrl.store.settings.repeat == 'one'
                              ? 'Repeat'
                              : (ctrl.store.settings.repeat == 'next'
                                  ? 'Next'
                                  : 'Stop'),
                          color: ctrl.store.settings.repeat == 'off'
                              ? palette.subtext
                              : palette.accent2,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            const modes = ['next', 'one', 'off'];
                            final next = modes[
                                (modes.indexOf(ctrl.store.settings.repeat) + 1) %
                                    modes.length];
                            ctrl.updateSettings(
                              ctrl.store.settings.copyWith(repeat: next),
                            );
                          },
                        ),
                      if (tr != null && mo != null)
                        _dockAction(
                          icon: isDownloaded
                              ? Icons.download_done_rounded
                              : (isDownloading
                                  ? Icons.close_rounded
                                  : Icons.download_outlined),
                          label: isDownloaded
                              ? 'Saved'
                              : (isDownloading
                                  ? '${((dlProg ?? 0) * 100).round()}%'
                                  : 'Save'),
                          color: isDownloaded
                              ? palette.success
                              : (isDownloading ? palette.accent : palette.subtext),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            if (isDownloaded) {
                              ctrl.downloads.delete(tr);
                            } else if (isDownloading) {
                              ctrl.downloads.cancel(tr);
                            } else {
                              ctrl.downloads.download(tr, mo.surahUrl(tr.surah));
                            }
                          },
                        ),
                      _dockAction(
                        icon: ctrl.sleepUntil != null
                            ? Icons.bedtime_rounded
                            : Icons.bedtime_outlined,
                        label: ctrl.sleepUntil != null ? 'Sleep on' : 'Sleep',
                        color: ctrl.sleepUntil != null
                            ? palette.warn
                            : palette.subtext,
                        onTap: () => _pickSleepTimer(context),
                      ),
                    ],
                  ),
                ),

                // Hifz / Ayah Repeat card
                if (radio == null) ...[
                  const SizedBox(height: 16),
                  _HifzCard(ctrl: ctrl, palette: palette),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _dockAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(height: 5),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  void _pickSleepTimer(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Sleep timer',
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final mins in [0, 10, 15, 30, 45, 60])
                    ActionChip(
                      label: Text(mins == 0 ? 'Turn off' : '$mins min'),
                      onPressed: () {
                        ctrl.setSleepTimer(
                          mins == 0 ? null : Duration(minutes: mins),
                        );
                        Navigator.pop(context);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HifzCard extends StatelessWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const _HifzCard({required this.ctrl, required this.palette});

  @override
  Widget build(BuildContext context) {
    final rep = ctrl.repeater;
    final hasTimings = (ctrl.currentTimings?.isNotEmpty ?? false);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: rep != null ? palette.accent2Soft : palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: rep != null
              ? palette.accent2.withValues(alpha: 0.6)
              : palette.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: palette.accent2Soft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.auto_stories_rounded,
                  color: palette.accent2,
                  size: 17,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hifz · Ayah repeat',
                      style: TextStyle(
                        color: palette.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      rep != null
                          ? rep.statusLabel
                          : (hasTimings
                              ? 'Loop ayahs with custom pauses'
                              : 'Available for 115 timed recordings'),
                      style: TextStyle(
                        color: rep != null ? palette.accent2 : palette.subtext,
                        fontSize: 12,
                        fontWeight: rep != null ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (rep != null)
                TextButton(
                  onPressed: ctrl.stopAyahRepeat,
                  child: Text('Stop', style: TextStyle(color: palette.live)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: Icon(
                    ctrl.abMarkA == null
                        ? Icons.bookmark_add_outlined
                        : Icons.bookmark_added_rounded,
                    size: 18,
                  ),
                  label: Text(
                    ctrl.abMarkA == null ? 'Mark A–B' : 'Set B (A=${ctrl.abMarkA})',
                  ),
                  onPressed: hasTimings ? ctrl.markAB : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: const Text('Configure'),
                  onPressed: hasTimings ? () => _openHifzDialog(context) : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openHifzDialog(BuildContext context) {
    final maxAyah = ctrl.totalAyahsInCurrent;
    if (maxAyah <= 0) return;
    final cfg = ctrl.store.settings.hifz;
    var from = cfg.from.clamp(1, maxAyah);
    var to = cfg.to.clamp(from, maxAyah);
    var each = cfg.each.clamp(1, 99);
    var times = cfg.times.clamp(0, 99);
    var gap = cfg.gap.clamp(0, 60);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ayah repeat (1–$maxAyah)',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                _stepper('From ayah', from, 1, maxAyah, (v) => setState(() {
                  from = v;
                  if (to < from) to = from;
                })),
                _stepper('To ayah', to, from, maxAyah, (v) => setState(() => to = v)),
                _stepper('Each ayah', each, 1, 99, (v) => setState(() => each = v)),
                _stepper('Whole range (0 = loop)', times, 0, 99, (v) => setState(() => times = v)),
                _stepper('Silence gap (sec)', gap, 0, 60, (v) => setState(() => gap = v)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      ctrl.startAyahRepeat(HifzConfig(
                        from: from,
                        to: to,
                        each: each,
                        times: times,
                        gap: gap,
                      ));
                      Navigator.pop(context);
                    },
                    child: const Text('Start ayah repeat'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepper(
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> onChanged,
  ) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: TextStyle(color: palette.text, fontSize: 14)),
            ),
            IconButton(
              icon: const Icon(Icons.remove_circle_outline_rounded),
              onPressed: value > min ? () => onChanged(value - 1) : null,
            ),
            SizedBox(
              width: 40,
              child: Text(
                '$value',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: value < max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      );
}
