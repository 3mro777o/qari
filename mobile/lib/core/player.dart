import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

import 'api.dart';
import 'downloads.dart';
import 'models.dart';
import 'norm.dart';
import 'preloader.dart';
import 'store.dart';

class RiwayaOption {
  final int id;
  final String name;
  final int count;

  const RiwayaOption({required this.id, required this.name, required this.count});
}

class QariPick {
  final ReciterEntry reciter;
  final Moshaf moshaf;

  const QariPick({required this.reciter, required this.moshaf});
}

class QariAppController extends ChangeNotifier {
  late final QariApi api;
  late final QariStore store;
  late final DownloadManager downloads;
  TrackPreloader? preloader;
  AudioPlayer? _player;
  AudioPlayer get player => _player ??= _createAudioPlayer();

  AudioPlayer _createAudioPlayer() {
    final bufSec = store.settings.bufferSec.clamp(15, 120);
    final minSec = math.min(15, bufSec ~/ 2).clamp(5, bufSec);
    return AudioPlayer(
      audioLoadConfiguration: AudioLoadConfiguration(
        androidLoadControl: AndroidLoadControl(
          minBufferDuration: Duration(seconds: minSec),
          maxBufferDuration: Duration(seconds: bufSec),
          bufferForPlaybackDuration: const Duration(milliseconds: 1200),
          bufferForPlaybackAfterRebufferDuration:
              const Duration(milliseconds: 2500),
        ),
        darwinLoadControl: DarwinLoadControl(
          preferredForwardBufferDuration: Duration(seconds: bufSec),
        ),
      ),
    );
  }

  Catalog? catalog;
  List<LanguageOption> availableLanguages = const [];
  List<TimingRead>? _timingReads;
  final Map<String, List<AyahTiming>> _ayahCache = {};

  bool loading = true;
  String? error;
  String? statusBanner;

  // Current playback state
  Track? currentTrack;
  RadioStation? currentRadio;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool playing = false;
  bool buffering = false;

  // Random recipe session
  Recipe? activeRecipe;
  final List<HistoryEntry> _shuffleHistory = [];
  int _shuffleIndex = -1;
  final Set<String> _shuffleSeen = {};
  final _rng = math.Random();

  // Ayah repeat (Hifz)
  AyahRepeater? repeater;
  List<AyahTiming>? currentTimings;
  int? abMarkA;
  Timer? _gapTimer;

  // Sleep timer
  DateTime? sleepUntil;
  Timer? _sleepTimer;

  DateTime _lastProgressSave = DateTime.fromMillisecondsSinceEpoch(0);
  final List<StreamSubscription<dynamic>> _subs = [];
  int _playSeq = 0;

  bool get hasPlayback => currentTrack != null || currentRadio != null;
  bool get isOffline => catalog != null && api.offline;

  List<Recipe> get allRecipes => [...builtinRecipes, ...store.recipes];

  Future<void> init() async {
    final docs = await getApplicationDocumentsDirectory();
    final cache = await getTemporaryDirectory();
    api = QariApi(cacheDir: Directory('${cache.path}/qari_cache'));
    store = QariStore(File('${docs.path}/state.json'));
    downloads = DownloadManager(Directory('${docs.path}/downloads'));
    downloads.addListener(notifyListeners);
    preloader = TrackPreloader(Directory('${cache.path}/qari_preload'));
    preloader!.addListener(notifyListeners);

    await store.load();
    await downloads.scan();

    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.speech());

    await player.setSpeed(store.settings.speed);

    _subs.add(player.positionStream.listen(_onPosition));
    _subs.add(player.durationStream.listen((d) {
      duration = d ?? Duration.zero;
      repeater?.durationSec = duration.inMilliseconds / 1000.0;
      notifyListeners();
    }));
    _subs.add(player.playerStateStream.listen((st) {
      playing = st.playing;
      buffering = st.processingState == ProcessingState.loading ||
          st.processingState == ProcessingState.buffering;
      if (st.processingState == ProcessingState.completed) {
        _onTrackCompleted();
      }
      notifyListeners();
    }));

    await reloadCatalog();
  }

  Future<void> reloadCatalog() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      catalog = await api.loadCatalog(store.settings.lang);
      loading = false;
      notifyListeners();
      // Load languages & timing reads lazily in background.
      unawaited(_loadExtras());
    } catch (e) {
      loading = false;
      error = e.toString();
      notifyListeners();
    }
  }

  Future<void> _loadExtras() async {
    try {
      availableLanguages = await api.languages();
      notifyListeners();
    } catch (_) {}
    try {
      _timingReads = await api.timingReads();
    } catch (_) {}
  }

  void flash(String msg) {
    statusBanner = msg;
    notifyListeners();
  }

  void clearFlash() {
    if (statusBanner != null) {
      statusBanner = null;
      notifyListeners();
    }
  }

  // --- Catalog queries (matching Go's internal/ui/data.go) ---

  String styleName(Moshaf mo) {
    final style = mo.moshafType % 10;
    if (style == 1) return 'Murattal';
    if (style == 2) return 'Mujawwad';
    if (style == 3) return 'Teaching';
    final idx = mo.name.indexOf(' - ');
    return idx >= 0 ? mo.name.substring(idx + 3).trim() : '';
  }

  String riwayahName(Moshaf mo, {bool short = false}) {
    var name = catalog?.riwayat[mo.rewayaId] ?? '';
    if (name.isEmpty) {
      final idx = mo.name.indexOf(' - ');
      name = idx >= 0 ? mo.name.substring(0, idx) : mo.name;
    }
    for (final p in ['Rewayat ', 'Riwayat ', 'rewayat ', 'riwayat ']) {
      if (name.startsWith(p)) {
        name = name.substring(p.length);
      }
    }
    name = name.trim();
    if (short) {
      for (final sep in [" A'n ", ' An ', " 'An ", ' an ']) {
        final idx = name.indexOf(sep);
        if (idx > 0) return name.substring(0, idx);
      }
    }
    return name;
  }

  String moshafLabel(Moshaf mo, {bool short = false}) {
    final r = riwayahName(mo, short: short);
    final st = styleName(mo);
    if (r.isEmpty) return mo.name;
    if (st.isEmpty || r.toLowerCase().contains(st.toLowerCase())) return r;
    return '$r · $st';
  }

  Moshaf? findMoshaf(ReciterEntry? r, int id) {
    if (r == null) return null;
    for (final mo in r.moshaf) {
      if (mo.id == id) return mo;
    }
    return null;
  }

  Moshaf? bestMoshaf(
    ReciterEntry r, {
    int rewaya = 0,
    int surah = 0,
    bool strict = false,
  }) {
    List<int> rank(Moshaf mo) {
      final rw = (catalog?.riwayat[mo.rewayaId] ?? '').toLowerCase();
      final hafs = mo.rewayaId == 1 || (mo.name.toLowerCase() + rw).contains('hafs');
      final style = const {1: 3, 2: 2, 3: 1}[mo.moshafType % 10] ?? 0;
      return [
        rewaya > 0 && mo.rewayaId == rewaya ? 1 : 0,
        hafs ? 1 : 0,
        mo.surahTotal >= 114 ? 1 : 0,
        style,
        mo.surahTotal,
        -mo.id,
      ];
    }

    int cmpRank(List<int> a, List<int> b) {
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return a[i].compareTo(b[i]);
      }
      return 0;
    }

    Moshaf? out;
    List<int>? bestKey;
    for (final mo in r.moshaf) {
      if (strict && rewaya > 0 && mo.rewayaId != rewaya) continue;
      if (surah > 0 && !mo.surahSet.contains(surah)) continue;
      final k = rank(mo);
      if (out == null || cmpRank(k, bestKey!) > 0) {
        out = mo;
        bestKey = k;
      }
    }
    return out;
  }

  List<ReciterEntry> filteredQaris(String query) {
    final cat = catalog;
    if (cat == null) return const [];
    final st = store.settings;
    final out = cat.reciters.where((r) {
      if (!st.showAll && !r.wellKnown && !store.favorites.contains(r.id)) {
        return false;
      }
      if (!Norm.match(r.search, query)) return false;
      if (st.rewaya > 0 && !r.moshaf.any((m) => m.rewayaId == st.rewaya)) {
        return false;
      }
      return true;
    }).toList();

    out.sort((a, b) {
      final nameCmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (st.sort == 'name') {
        return nameCmp != 0 ? nameCmp : a.id.compareTo(b.id);
      }
      if (st.sort == 'updated') {
        final d = b.date.compareTo(a.date);
        if (d != 0) return d;
        final l = b.listens.compareTo(a.listens);
        return l != 0 ? l : nameCmp;
      }
      final l = b.listens.compareTo(a.listens);
      if (l != 0) return l;
      final k = (b.known ? 1 : 0).compareTo(a.known ? 1 : 0);
      if (k != 0) return k;
      return nameCmp != 0 ? nameCmp : a.id.compareTo(b.id);
    });
    return out;
  }

  List<QariPick> qarisForSurah(int surah, String query) {
    final out = <QariPick>[];
    for (final r in filteredQaris(query)) {
      final mo = bestMoshaf(r, rewaya: store.settings.rewaya, surah: surah, strict: true);
      if (mo != null) out.add(QariPick(reciter: r, moshaf: mo));
    }
    return out;
  }

  List<SurahEntry> filteredSurahs(String query, {List<int>? onlyIds}) {
    final cat = catalog;
    if (cat == null) return const [];
    final q = query.trim();
    final num = int.tryParse(q);
    final exact = <SurahEntry>[];
    final rest = <SurahEntry>[];
    final allow = onlyIds?.toSet();

    for (final s in cat.surahs) {
      if (allow != null && !allow.contains(s.id)) continue;
      final matched = num != null && num > 0
          ? s.id.toString().startsWith(q) ||
              s.id.toString().padLeft(3, '0').startsWith(q)
          : Norm.match(s.search, q);
      if (!matched) continue;
      if (num != null && s.id == num) {
        exact.add(s);
      } else {
        rest.add(s);
      }
    }
    return [...exact, ...rest];
  }

  List<RiwayaOption> riwayaOptions() {
    final cat = catalog;
    if (cat == null) return const [];
    final counts = <int, int>{};
    for (final r in cat.reciters) {
      final seen = <int>{};
      for (final mo in r.moshaf) {
        if (mo.rewayaId > 0 && seen.add(mo.rewayaId)) {
          counts[mo.rewayaId] = (counts[mo.rewayaId] ?? 0) + 1;
        }
      }
    }
    final list = counts.entries
        .map((e) => RiwayaOption(
              id: e.key,
              name: riwayahName(Moshaf(
                id: 0,
                name: 'Riwayah ${e.key}',
                rewayaId: e.key,
                server: '',
                surahTotal: 0,
                moshafType: 0,
                surahList: '',
              )),
              count: e.value,
            ))
        .toList()
      ..sort((a, b) {
        final c = b.count.compareTo(a.count);
        return c != 0 ? c : a.name.compareTo(b.name);
      });
    return [
      RiwayaOption(id: 0, name: 'All riwayat', count: cat.reciters.length),
      ...list,
    ];
  }

  Map<int, double> heardForMoshaf(int reciterId, int moshafId) {
    final out = <int, double>{};
    for (final p in store.progress.values) {
      if (p.track.reciter == reciterId &&
          p.track.moshaf == moshafId &&
          (p.finished || p.position >= 5)) {
        out[p.track.surah] = math.max(out[p.track.surah] ?? 0, p.fraction);
      }
    }
    return out;
  }

  // --- Playback ---

  Future<void> playSurah(
    Track track, {
    bool fromStart = false,
    bool keepRecipe = false,
  }) async {
    final cat = catalog;
    if (cat == null) return;
    final rec = cat.reciter(track.reciter);
    final mo = findMoshaf(rec, track.moshaf);
    if (rec == null || mo == null) {
      flash('Recording not found');
      return;
    }

    if (!keepRecipe) activeRecipe = null;
    stopAyahRepeat(silent: true);
    currentTimings = null;
    abMarkA = null;

    final seq = ++_playSeq;
    currentTrack = track;
    currentRadio = null;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();

    final local = downloads.localPath(track);
    final remoteUrl = mo.surahUrl(track.surah);
    final uri = local != null
        ? Uri.file(local)
        : (preloader != null
            ? await preloader!.resolveUri(track, remoteUrl)
            : Uri.parse(remoteUrl));
    final surahName = cat.surahName(track.surah);

    final saved = store.progress[track.key];
    final resumePos = (!fromStart && saved != null && !saved.finished && saved.position >= 5)
        ? Duration(milliseconds: (saved.position * 1000).round())
        : Duration.zero;

    try {
      final source = AudioSource.uri(
        uri,
        tag: MediaItem(
          id: track.key,
          title: '${track.surah.toString().padLeft(3, '0')} · $surahName',
          artist: rec.name,
          album: moshafLabel(mo, short: true),
        ),
      );
      await player.setAudioSource(source, initialPosition: resumePos);
      if (seq != _playSeq) return;
      await player.setSpeed(store.settings.speed);
      store.recordPlay(rec.id);
      store.logHistory(HistoryEntry(
        time: DateTime.now().toUtc(),
        track: track,
        recipe: activeRecipe?.name ?? '',
      ));
      store.last = track;
      unawaited(store.save());
      unawaited(player.play());
      unawaited(_prefetchTimings(track, mo));
      _schedulePreloads();
    } catch (e) {
      flash('Playback error: $e');
    }
  }

  Future<void> playRadio(RadioStation station, {bool keepRecipe = false}) async {
    if (!keepRecipe) activeRecipe = null;
    stopAyahRepeat(silent: true);
    currentTimings = null;
    abMarkA = null;

    final seq = ++_playSeq;
    currentTrack = null;
    currentRadio = station;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();

    try {
      final source = AudioSource.uri(
        Uri.parse(station.url),
        tag: MediaItem(
          id: 'radio/${station.id}',
          title: station.name,
          artist: 'Live Quran Radio',
        ),
      );
      await player.setAudioSource(source);
      if (seq != _playSeq) return;
      store.logHistory(HistoryEntry(
        time: DateTime.now().toUtc(),
        radio: station.id,
        recipe: activeRecipe?.name ?? '',
      ));
      unawaited(store.save());
      unawaited(player.play());
    } catch (e) {
      flash('Radio error: $e');
    }
  }

  Future<void> togglePlayPause() async {
    if (!hasPlayback) {
      if (store.last != null) {
        await playSurah(store.last!);
      }
      return;
    }
    if (player.playing) {
      await player.pause();
      _saveCurrentProgress(force: true);
    } else {
      await player.play();
    }
  }

  Future<void> seek(Duration target) async {
    if (currentRadio != null) return;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (duration > Duration.zero && target > duration ? duration : target);
    await player.seek(clamped);
    position = clamped;
    notifyListeners();
  }

  Future<void> seekBy(Duration delta) => seek(position + delta);

  Future<void> nextTrack() async {
    if (activeRecipe != null) {
      await shuffleNext();
      return;
    }
    final tr = currentTrack;
    if (tr == null || catalog == null) return;
    final rec = catalog!.reciter(tr.reciter);
    final mo = findMoshaf(rec, tr.moshaf);
    if (mo == null) return;
    final ids = mo.sortedSurahs;
    final idx = ids.indexOf(tr.surah);
    if (idx >= 0 && idx + 1 < ids.length) {
      await playSurah(
        Track(reciter: tr.reciter, moshaf: tr.moshaf, surah: ids[idx + 1]),
        fromStart: true,
      );
    }
  }

  Future<void> prevTrack() async {
    if (activeRecipe != null) {
      await shufflePrev();
      return;
    }
    final tr = currentTrack;
    if (tr == null || catalog == null) return;
    final rec = catalog!.reciter(tr.reciter);
    final mo = findMoshaf(rec, tr.moshaf);
    if (mo == null) return;
    final ids = mo.sortedSurahs;
    final idx = ids.indexOf(tr.surah);
    if (idx > 0) {
      await playSurah(
        Track(reciter: tr.reciter, moshaf: tr.moshaf, surah: ids[idx - 1]),
        fromStart: true,
      );
    }
  }

  void _onPosition(Duration pos) {
    position = pos;
    final posSec = pos.inMilliseconds / 1000.0;
    final rep = repeater;
    if (rep != null && currentTrack != null && playing) {
      final act = rep.onPosition(posSec);
      if (act.endMessage != null) {
        stopAyahRepeat(silent: true);
        flash(act.endMessage!);
      } else if (act.seekSec != null) {
        final target = Duration(milliseconds: (act.seekSec! * 1000).round());
        if (act.gap && rep.config.gap > 0) {
          rep.gapping = true;
          unawaited(player.pause());
          _gapTimer?.cancel();
          _gapTimer = Timer(Duration(seconds: rep.config.gap), () {
            if (repeater == rep) {
              rep.gapping = false;
              unawaited(player.seek(target).then((_) => player.play()));
              notifyListeners();
            }
          });
        } else {
          unawaited(player.seek(target));
        }
      }
    }
    _saveCurrentProgress();
    notifyListeners();
  }

  void _saveCurrentProgress({bool force = false, bool finished = false}) {
    final tr = currentTrack;
    if (tr == null || currentRadio != null) return;
    final now = DateTime.now();
    if (!force && !finished && now.difference(_lastProgressSave).inSeconds < 5) {
      return;
    }
    _lastProgressSave = now;
    final posSec = position.inMilliseconds / 1000.0;
    final durSec = duration.inMilliseconds / 1000.0;
    if (finished || posSec >= 3) {
      store.setProgress(tr, finished ? durSec : posSec, durSec, finished);
      unawaited(store.save());
    }
  }

  void _onTrackCompleted() {
    if (currentRadio != null) return;
    _saveCurrentProgress(force: true, finished: true);
    if (repeater != null) return;
    if (activeRecipe != null) {
      unawaited(shuffleNext());
      return;
    }
    if (store.settings.repeat == 'one') {
      unawaited(player.seek(Duration.zero).then((_) => player.play()));
    } else if (store.settings.repeat == 'next') {
      unawaited(nextTrack());
    }
  }

  // --- Ayah Repeat (Hifz) ---

  Future<void> _prefetchTimings(Track track, Moshaf mo) async {
    _timingReads ??= await api.timingReads().catchError((_) => <TimingRead>[]);
    final readId = QariApi.readFor(_timingReads!, mo);
    if (readId == 0) return;
    final key = '$readId/${track.surah}';
    try {
      final list = _ayahCache[key] ?? await api.ayahTimings(readId, track.surah);
      _ayahCache[key] = list;
      if (currentTrack == track) {
        currentTimings = list;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<List<AyahTiming>> ensureTimingsForCurrent() async {
    if (currentTimings != null) return currentTimings!;
    final tr = currentTrack;
    if (tr == null || catalog == null) return const [];
    final mo = findMoshaf(catalog!.reciter(tr.reciter), tr.moshaf);
    if (mo == null) return const [];
    await _prefetchTimings(tr, mo);
    return currentTimings ?? const [];
  }

  int get currentAyahNumber {
    final t = currentTimings;
    if (t == null || t.isEmpty) return 0;
    final a = AyahRepeater.ayahAt(t, position.inMilliseconds / 1000.0);
    return a > 0 ? a : 0;
  }

  int get totalAyahsInCurrent {
    final t = currentTimings;
    if (t == null || t.isEmpty) return 0;
    return t.last.ayah;
  }

  Future<void> startAyahRepeat(HifzConfig cfg) async {
    final t = await ensureTimingsForCurrent();
    if (t.isEmpty) {
      flash('No ayah timings available for this recording');
      return;
    }
    final maxAyah = t.last.ayah;
    final from = cfg.from.clamp(1, maxAyah);
    final to = cfg.to.clamp(from, maxAyah);
    final normalized = cfg.copyWith(from: from, to: to);
    store.settings = store.settings.copyWith(hifz: normalized);
    unawaited(store.save());

    _gapTimer?.cancel();
    final rep = AyahRepeater(
      config: normalized,
      timings: t,
      durationSec: duration.inMilliseconds / 1000.0,
    );
    repeater = rep;
    abMarkA = null;
    final (startSec, _) = rep.span(from);
    rep.seeking = true;
    await player.seek(Duration(milliseconds: (startSec * 1000).round()));
    if (!player.playing) unawaited(player.play());
    notifyListeners();
  }

  void stopAyahRepeat({bool silent = false}) {
    _gapTimer?.cancel();
    repeater = null;
    abMarkA = null;
    if (!silent) notifyListeners();
  }

  Future<void> markAB() async {
    final t = await ensureTimingsForCurrent();
    if (t.isEmpty) {
      flash('No ayah timings for this recording');
      return;
    }
    final cur = math.max(1, currentAyahNumber);
    if (abMarkA == null) {
      abMarkA = cur;
      flash('Marked start: Ayah $cur — tap again for end');
    } else {
      final a = math.min(abMarkA!, cur);
      final b = math.max(abMarkA!, cur);
      await startAyahRepeat(store.settings.hifz.copyWith(from: a, to: b));
      flash('Repeating Ayah $a–$b');
    }
  }

  // --- Random Recipes ---

  List<HistoryEntry> _recipePool(Recipe r) {
    final cat = catalog;
    if (cat == null) return const [];
    if (r.radio) {
      return [
        for (final st in cat.radios)
          if (r.qaris != 'fav' || store.favRadios.contains(st.id))
            HistoryEntry(time: DateTime.now().toUtc(), radio: st.id),
      ];
    }
    final surahIds = r.surahs.isEmpty ? [for (var i = 1; i <= 114; i++) i] : r.surahs;
    final out = <HistoryEntry>[];
    for (final rec in cat.reciters) {
      if (r.known && !rec.wellKnown) continue;
      if (r.qaris == 'fav' && !store.favorites.contains(rec.id)) continue;
      if (r.qaris == 'set' && !r.reciters.contains(rec.id)) continue;

      final matchingMoshafs = rec.moshaf.where((mo) {
        if (r.riwayat.isNotEmpty && !r.riwayat.contains(mo.rewayaId)) return false;
        if (r.styles.isNotEmpty && !r.styles.contains(mo.moshafType % 10)) {
          return false;
        }
        return true;
      }).toList();
      if (matchingMoshafs.isEmpty) continue;

      for (final s in surahIds) {
        Moshaf? chosen;
        for (final mo in matchingMoshafs) {
          if (mo.surahSet.contains(s)) {
            chosen = mo;
            break;
          }
        }
        if (chosen != null) {
          out.add(HistoryEntry(
            time: DateTime.now().toUtc(),
            track: Track(reciter: rec.id, moshaf: chosen.id, surah: s),
          ));
        }
      }
    }
    return out;
  }

  Future<void> startRecipe(Recipe r) async {
    activeRecipe = r;
    _shuffleHistory.clear();
    _shuffleIndex = -1;
    _shuffleSeen.clear();
    store.settings = store.settings.copyWith(recipe: r.name);
    unawaited(store.save());
    await shuffleNext();
  }

  /// Starts a random session locked to a single surah (only the reciter changes).
  Future<void> startRandomQariForSurah(int surahId) async {
    final name = catalog?.surahName(surahId) ?? 'Surah $surahId';
    await startRecipe(
      Recipe(
        name: '$name · Random Qari',
        surahs: [surahId],
      ),
    );
  }

  /// Starts a random session locked to a single Qari (only the surah changes).
  Future<void> startRandomSurahForQari(ReciterEntry reciter, {Moshaf? moshaf}) async {
    await startRecipe(
      Recipe(
        name: '${reciter.name} · Random',
        qaris: 'set',
        reciters: [reciter.id],
        riwayat: moshaf != null && moshaf.rewayaId > 0 ? [moshaf.rewayaId] : const [],
        styles: moshaf != null && (moshaf.moshafType % 10) > 0
            ? [moshaf.moshafType % 10]
            : const [],
      ),
    );
  }

  /// Ensures at least [lookahead] entries exist ahead of [_shuffleIndex].
  void _fillShuffleQueue() {
    final r = activeRecipe;
    if (r == null) return;
    final lookahead = math.max(1, store.settings.preloadCount);
    final targetLen = (_shuffleIndex < 0 ? 0 : _shuffleIndex + 1) + lookahead;
    if (_shuffleHistory.length >= targetLen) return;

    final pool = _recipePool(r);
    if (pool.isEmpty) return;

    String key(HistoryEntry e) => '${e.radio}/${e.track.reciter}/${e.track.surah}';
    while (_shuffleHistory.length < targetLen) {
      var fresh = pool.where((e) => !_shuffleSeen.contains(key(e))).toList();
      if (fresh.isEmpty) {
        _shuffleSeen.clear();
        fresh = pool;
      }
      final pick = fresh[_rng.nextInt(fresh.length)];
      _shuffleSeen.add(key(pick));
      _shuffleHistory.add(pick);
    }
  }

  /// Upcoming tracks in the current playback session (random queue or sequential).
  List<Track> get upcomingTracks {
    final limit = math.max(1, store.settings.preloadCount);
    if (activeRecipe != null) {
      if (activeRecipe!.radio) return const [];
      _fillShuffleQueue();
      final out = <Track>[];
      for (var i = _shuffleIndex + 1;
          i < _shuffleHistory.length && out.length < limit;
          i++) {
        final e = _shuffleHistory[i];
        if (!e.isRadio && e.track.isValid) out.add(e.track);
      }
      return out;
    }
    final tr = currentTrack;
    final cat = catalog;
    if (tr == null || cat == null || store.settings.repeat != 'next') {
      return const [];
    }
    final mo = findMoshaf(cat.reciter(tr.reciter), tr.moshaf);
    if (mo == null) return const [];
    final ids = mo.sortedSurahs;
    final idx = ids.indexOf(tr.surah);
    if (idx < 0) return const [];
    final out = <Track>[];
    for (var i = idx + 1; i < ids.length && out.length < limit; i++) {
      out.add(Track(reciter: tr.reciter, moshaf: tr.moshaf, surah: ids[i]));
    }
    return out;
  }

  bool isTrackPreloaded(Track track) =>
      downloads.isDownloaded(track) || (preloader?.isReady(track) ?? false);

  bool isTrackPreloading(Track track) => preloader?.isLoading(track) ?? false;

  void _schedulePreloads() {
    final pre = preloader;
    final cat = catalog;
    if (pre == null || cat == null) return;
    final count = store.settings.preloadCount;
    if (count <= 0) {
      unawaited(pre.clearAll());
      return;
    }
    final nextList = upcomingTracks.take(count).toList();
    final targets = <(Track, String)>[];
    for (final tr in nextList) {
      if (downloads.isDownloaded(tr)) continue;
      final mo = findMoshaf(cat.reciter(tr.reciter), tr.moshaf);
      if (mo == null) continue;
      targets.add((tr, mo.surahUrl(tr.surah)));
    }
    final maxBytes = store.settings.preloadMb * 1024 * 1024;
    unawaited(pre.preloadQueue(
      targets,
      maxBytes: maxBytes,
      keepCurrent: currentTrack,
    ));
  }

  Future<void> shuffleNext() async {
    final r = activeRecipe;
    if (r == null) return;
    _fillShuffleQueue();
    if (_shuffleIndex + 1 >= _shuffleHistory.length) {
      activeRecipe = null;
      flash('No matches for "${r.name}"');
      notifyListeners();
      return;
    }
    _shuffleIndex++;
    _fillShuffleQueue();
    await _playHistoryEntry(_shuffleHistory[_shuffleIndex], fromStart: true);
  }

  Future<void> shufflePrev() async {
    if (_shuffleIndex <= 0) {
      flash('Nothing earlier in this random session');
      return;
    }
    _shuffleIndex--;
    await _playHistoryEntry(_shuffleHistory[_shuffleIndex], fromStart: false);
  }

  Future<void> _playHistoryEntry(HistoryEntry e, {required bool fromStart}) async {
    if (e.isRadio) {
      final st = catalog?.radio(e.radio);
      if (st != null) await playRadio(st, keepRecipe: true);
    } else {
      await playSurah(e.track, fromStart: fromStart, keepRecipe: true);
    }
  }

  void addCustomRecipe(Recipe r) {
    store.recipes.removeWhere((x) => x.name == r.name);
    store.recipes.add(r);
    unawaited(store.save());
    notifyListeners();
  }

  void deleteCustomRecipe(String name) {
    store.recipes.removeWhere((x) => x.name == name);
    unawaited(store.save());
    notifyListeners();
  }

  // --- Favorites, Settings, Sleep Timer ---

  void toggleFavoriteQari(int id) {
    store.toggleFavorite(id);
    unawaited(store.save());
    notifyListeners();
  }

  void toggleFavoriteRadio(int id) {
    store.toggleFavRadio(id);
    unawaited(store.save());
    notifyListeners();
  }

  void forgetProgress(Track track) {
    store.forget(track);
    unawaited(store.save());
    notifyListeners();
  }

  void deleteHistoryAt(int reversedIndex) {
    final actual = store.history.length - 1 - reversedIndex;
    if (actual >= 0 && actual < store.history.length) {
      store.history.removeAt(actual);
      unawaited(store.save());
      notifyListeners();
    }
  }

  Future<void> updateSettings(AppSettings next, {bool reload = false}) async {
    final speedChanged = next.speed != store.settings.speed;
    final preloadChanged = next.preloadCount != store.settings.preloadCount ||
        next.preloadMb != store.settings.preloadMb;
    final bufferChanged = next.bufferSec != store.settings.bufferSec;
    store.settings = next;
    unawaited(store.save());
    if (speedChanged) {
      await player.setSpeed(next.speed);
    }
    if (preloadChanged) {
      _schedulePreloads();
    }
    if (bufferChanged) {
      flash('Buffer size (${next.bufferSec}s) will apply on next app launch');
    }
    notifyListeners();
    if (reload) {
      await reloadCatalog();
    }
  }

  void setSleepTimer(Duration? dur) {
    _sleepTimer?.cancel();
    if (dur == null) {
      sleepUntil = null;
      notifyListeners();
      return;
    }
    sleepUntil = DateTime.now().add(dur);
    _sleepTimer = Timer(dur, () {
      sleepUntil = null;
      unawaited(player.pause());
      _saveCurrentProgress(force: true);
      flash('Sleep timer ended');
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _gapTimer?.cancel();
    _sleepTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    downloads.removeListener(notifyListeners);
    preloader?.removeListener(notifyListeners);
    preloader?.dispose();
    _player?.dispose();
    super.dispose();
  }
}
