import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/player.dart';
import '../themes.dart';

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
        : '${tr!.surah.toString().padLeft(3, '0')} · ${cat?.surahName(tr.surah) ?? 'Surah ${tr.surah}'}';
    final subtitle = radio != null
        ? 'LIVE RADIO'
        : (cat?.reciter(tr!.reciter)?.name ?? '');

    final frac = (ctrl.duration.inMilliseconds > 0 && radio == null)
        ? (ctrl.position.inMilliseconds / ctrl.duration.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: palette.bg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => FullPlayerSheet(ctrl: ctrl, palette: palette),
      ),
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 6),
        decoration: BoxDecoration(
          color: palette.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: (radio != null ? palette.live : palette.accent)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      radio != null ? Icons.radio_rounded : Icons.menu_book_rounded,
                      color: radio != null ? palette.live : palette.accent,
                      size: 20,
                    ),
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
                                  ? 'Random: ${ctrl.activeRecipe!.name} · $subtitle'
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
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.accent,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: Icon(
                        ctrl.playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: palette.accent,
                        size: 30,
                      ),
                      onPressed: ctrl.togglePlayPause,
                    ),
                  IconButton(
                    icon: Icon(Icons.skip_next_rounded, color: palette.text),
                    onPressed: ctrl.nextTrack,
                  ),
                ],
              ),
            ),
            if (radio == null)
              LinearProgressIndicator(
                value: frac,
                minHeight: 2.5,
                backgroundColor: palette.border.withValues(alpha: 0.4),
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

        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.55,
          maxChildSize: 0.96,
          expand: false,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Badges row
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  if (radio != null)
                    _pill('LIVE RADIO', palette.live)
                  else if (mo != null)
                    _pill(ctrl.moshafLabel(mo, short: true), palette.accent2),
                  if (ctrl.activeRecipe != null)
                    _pill('Random: ${ctrl.activeRecipe!.name}', palette.accent),
                  if (isDownloaded) _pill('Offline', palette.success),
                  if (ctrl.sleepUntil != null)
                    _pill(
                      'Sleep ${ctrl.sleepUntil!.difference(DateTime.now()).inMinutes.clamp(0, 999)}m',
                      palette.warn,
                    ),
                ],
              ),
              const SizedBox(height: 20),
              // Surah / Radio title
              Text(
                radio != null
                    ? radio.name
                    : '${tr!.surah.toString().padLeft(3, '0')} · ${surah?.name ?? ''}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (surah != null && surah.arabic.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  surah.arabic,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                radio != null ? 'mp3quran.net' : (rec?.name ?? ''),
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.subtext, fontSize: 15),
              ),
              if (ctrl.currentAyahNumber > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'Ayah ${ctrl.currentAyahNumber} / ${ctrl.totalAyahsInCurrent}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.accent2,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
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
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(formatTime(ctrl.position),
                          style: TextStyle(color: palette.subtext, fontSize: 12)),
                      Text(formatTime(ctrl.duration),
                          style: TextStyle(color: palette.subtext, fontSize: 12)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // Transport controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    iconSize: 30,
                    color: palette.text,
                    icon: const Icon(Icons.skip_previous_rounded),
                    onPressed: ctrl.prevTrack,
                  ),
                  if (radio == null)
                    IconButton(
                      iconSize: 28,
                      color: palette.subtext,
                      icon: const Icon(Icons.replay_10_rounded),
                      onPressed: () => ctrl.seekBy(const Duration(seconds: -10)),
                    ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.bg,
                      shape: const CircleBorder(),
                      padding: const EdgeInsets.all(18),
                    ),
                    onPressed: ctrl.togglePlayPause,
                    child: ctrl.buffering
                        ? SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: palette.bg,
                            ),
                          )
                        : Icon(
                            ctrl.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 34,
                          ),
                  ),
                  if (radio == null)
                    IconButton(
                      iconSize: 28,
                      color: palette.subtext,
                      icon: const Icon(Icons.forward_10_rounded),
                      onPressed: () => ctrl.seekBy(const Duration(seconds: 10)),
                    ),
                  IconButton(
                    iconSize: 30,
                    color: palette.text,
                    icon: const Icon(Icons.skip_next_rounded),
                    onPressed: ctrl.nextTrack,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              // Secondary actions: Speed, Repeat, Download, Sleep
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (radio == null)
                    ActionChip(
                      avatar: Icon(Icons.speed_rounded, size: 18, color: palette.accent),
                      label: Text('${ctrl.store.settings.speed.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')}x'),
                      onPressed: () {
                        const speeds = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
                        final i = speeds.indexWhere(
                            (s) => (s - ctrl.store.settings.speed).abs() < 0.05);
                        final next = speeds[(i + 1) % speeds.length];
                        ctrl.updateSettings(ctrl.store.settings.copyWith(speed: next));
                      },
                    ),
                  if (radio == null)
                    ActionChip(
                      avatar: Icon(
                        ctrl.store.settings.repeat == 'one'
                            ? Icons.repeat_one_rounded
                            : (ctrl.store.settings.repeat == 'next'
                                ? Icons.repeat_rounded
                                : Icons.stop_circle_outlined),
                        size: 18,
                        color: palette.accent2,
                      ),
                      label: Text(ctrl.store.settings.repeat == 'one'
                          ? 'Repeat surah'
                          : (ctrl.store.settings.repeat == 'next'
                              ? 'Auto next'
                              : 'Stop after')),
                      onPressed: () {
                        const modes = ['next', 'one', 'off'];
                        final next = modes[(modes.indexOf(ctrl.store.settings.repeat) + 1) % modes.length];
                        ctrl.updateSettings(ctrl.store.settings.copyWith(repeat: next));
                      },
                    ),
                  if (tr != null && mo != null)
                    ActionChip(
                      avatar: Icon(
                        isDownloaded
                            ? Icons.download_done_rounded
                            : (isDownloading
                                ? Icons.close_rounded
                                : Icons.download_rounded),
                        size: 18,
                        color: isDownloaded ? palette.success : palette.accent,
                      ),
                      label: Text(isDownloaded
                          ? 'Downloaded'
                          : (isDownloading
                              ? '${((dlProg ?? 0) * 100).round()}%'
                              : 'Download')),
                      onPressed: () {
                        if (isDownloaded) {
                          ctrl.downloads.delete(tr);
                        } else if (isDownloading) {
                          ctrl.downloads.cancel(tr);
                        } else {
                          ctrl.downloads.download(tr, mo.surahUrl(tr.surah));
                        }
                      },
                    ),
                  ActionChip(
                    avatar: Icon(Icons.bedtime_outlined,
                        size: 18,
                        color: ctrl.sleepUntil != null ? palette.warn : palette.subtext),
                    label: Text(ctrl.sleepUntil != null ? 'Sleep On' : 'Sleep'),
                    onPressed: () => _pickSleepTimer(context),
                  ),
                ],
              ),
              // Hifz / Ayah repeat section
              if (radio == null) ...[
                const SizedBox(height: 22),
                _HifzCard(ctrl: ctrl, palette: palette),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _pill(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  void _pickSleepTimer(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('Sleep Timer',
                style: TextStyle(
                    color: palette.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 16)),
            for (final mins in [0, 10, 15, 30, 45, 60])
              ListTile(
                title: Text(
                  mins == 0 ? 'Off' : '$mins minutes',
                  style: TextStyle(color: palette.text),
                ),
                onTap: () {
                  ctrl.setSleepTimer(mins == 0 ? null : Duration(minutes: mins));
                  Navigator.pop(context);
                },
              ),
          ],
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: rep != null ? palette.accent2 : palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_rounded, color: palette.accent2, size: 18),
              const SizedBox(width: 8),
              Text(
                'Hifz · Ayah Repeat',
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              if (rep != null)
                TextButton(
                  onPressed: ctrl.stopAyahRepeat,
                  child: Text('Stop', style: TextStyle(color: palette.live)),
                ),
            ],
          ),
          if (rep != null) ...[
            const SizedBox(height: 6),
            Text(
              rep.statusLabel,
              style: TextStyle(
                color: palette.accent2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (!hasTimings) ...[
            const SizedBox(height: 6),
            Text(
              'Ayah timings are available for 115 supported recordings.',
              style: TextStyle(color: palette.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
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
                  label: Text(ctrl.abMarkA == null
                      ? 'Mark A–B'
                      : 'Set B (A=${ctrl.abMarkA})'),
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
    var cfg = ctrl.store.settings.hifz;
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
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Ayah Repeat (1–$maxAyah)',
                    style: TextStyle(
                        color: palette.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                _stepper('From ayah', from, 1, maxAyah, (v) => setState(() {
                      from = v;
                      if (to < from) to = from;
                    })),
                _stepper('To ayah', to, from, maxAyah,
                    (v) => setState(() => to = v)),
                _stepper('Each ayah', each, 1, 99,
                    (v) => setState(() => each = v)),
                _stepper('Whole range (0 = loop)', times, 0, 99,
                    (v) => setState(() => times = v)),
                _stepper('Silence gap (sec)', gap, 0, 60,
                    (v) => setState(() => gap = v)),
                const SizedBox(height: 14),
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
                    child: const Text('Start Ayah Repeat'),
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
      Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: palette.text)),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 38,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: palette.accent, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      );
}
