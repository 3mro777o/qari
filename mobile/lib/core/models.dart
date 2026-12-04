import 'dart:math' as math;

class Moshaf {
  final int id;
  final String name;
  final int rewayaId;
  final String server;
  final int surahTotal;
  final int moshafType;
  final String surahList;
  late final Set<int> surahSet = _parseSurahs(surahList);

  Moshaf({
    required this.id,
    required this.name,
    required this.rewayaId,
    required this.server,
    required this.surahTotal,
    required this.moshafType,
    required this.surahList,
  });

  factory Moshaf.fromJson(Map<String, dynamic> j) => Moshaf(
        id: (j['id'] as num?)?.toInt() ?? 0,
        name: (j['name'] as String?) ?? '',
        rewayaId: (j['rewaya_id'] as num?)?.toInt() ?? 0,
        server: (j['server'] as String?) ?? '',
        surahTotal: (j['surah_total'] as num?)?.toInt() ?? 0,
        moshafType: (j['moshaf_type'] as num?)?.toInt() ?? 0,
        surahList: (j['surah_list'] as String?) ?? '',
      );

  static Set<int> _parseSurahs(String raw) {
    final out = <int>{};
    for (final part in raw.split(',')) {
      final n = int.tryParse(part.trim());
      if (n != null && n >= 1 && n <= 114) out.add(n);
    }
    return out;
  }

  List<int> get sortedSurahs {
    final list = surahSet.toList()..sort();
    return list;
  }

  String surahUrl(int surah) {
    final base = server.endsWith('/') ? server : '$server/';
    return '$base${surah.toString().padLeft(3, '0')}.mp3';
  }
}

class ReciterEntry {
  final int id;
  final String name;
  final String arabic;
  final String search;
  final String date;
  final List<Moshaf> moshaf;
  final bool complete;
  final int listens;
  final bool known;

  ReciterEntry({
    required this.id,
    required this.name,
    required this.arabic,
    required this.search,
    required this.date,
    required this.moshaf,
    required this.complete,
    required this.listens,
    required this.known,
  });

  bool get wellKnown => complete && (known || listens > 0);
}

class SurahEntry {
  final int id;
  final String name;
  final String arabic;
  final String search;
  final int makkia;
  final int startPage;
  final int endPage;

  SurahEntry({
    required this.id,
    required this.name,
    required this.arabic,
    required this.search,
    required this.makkia,
    required this.startPage,
    required this.endPage,
  });

  String get revelation => makkia == 1 ? 'Meccan' : 'Medinan';

  String get pagesLabel {
    if (startPage <= 0) return '';
    if (endPage <= startPage) return 'p.$startPage';
    return 'pp.$startPage-$endPage';
  }
}

class RadioStation {
  final int id;
  final String name;
  final String url;
  final String search;

  RadioStation({
    required this.id,
    required this.name,
    required this.url,
    required this.search,
  });
}

class LanguageOption {
  final String locale;
  final String language;
  final String nativeName;

  LanguageOption({
    required this.locale,
    required this.language,
    required this.nativeName,
  });

  factory LanguageOption.fromJson(Map<String, dynamic> j) => LanguageOption(
        locale: (j['locale'] as String?) ?? '',
        language: (j['language'] as String?) ?? '',
        nativeName: (j['native'] as String?) ?? '',
      );
}

class TimingRead {
  final int id;
  final String folderUrl;

  TimingRead({required this.id, required this.folderUrl});

  factory TimingRead.fromJson(Map<String, dynamic> j) => TimingRead(
        id: (j['id'] as num?)?.toInt() ?? 0,
        folderUrl: (j['folder_url'] as String?) ?? '',
      );
}

class AyahTiming {
  final int ayah;
  final int startMs;
  final int endMs;

  AyahTiming({required this.ayah, required this.startMs, required this.endMs});

  factory AyahTiming.fromJson(Map<String, dynamic> j) => AyahTiming(
        ayah: (j['ayah'] as num?)?.toInt() ?? 0,
        startMs: (j['start_time'] as num?)?.toInt() ?? 0,
        endMs: (j['end_time'] as num?)?.toInt() ?? 0,
      );
}

class Catalog {
  final String lang;
  final List<ReciterEntry> reciters;
  final List<SurahEntry> surahs;
  final Map<int, String> riwayat;
  final List<RadioStation> radios;
  final Map<int, ReciterEntry> _byId;

  Catalog({
    required this.lang,
    required this.reciters,
    required this.surahs,
    required this.riwayat,
    required this.radios,
  }) : _byId = {for (final r in reciters) r.id: r};

  ReciterEntry? reciter(int id) => _byId[id];

  SurahEntry? surah(int n) =>
      (n >= 1 && n <= surahs.length) ? surahs[n - 1] : null;

  String surahName(int n) => surah(n)?.name ?? 'Surah $n';

  RadioStation? radio(int id) {
    for (final r in radios) {
      if (r.id == id) return r;
    }
    return null;
  }
}

class Track {
  final int reciter;
  final int moshaf;
  final int surah;

  const Track({required this.reciter, required this.moshaf, required this.surah});

  String get key => '$reciter/$moshaf/$surah';
  bool get isValid => reciter > 0 && moshaf > 0 && surah >= 1 && surah <= 114;

  Map<String, dynamic> toJson() => {
        'reciter': reciter,
        'moshaf': moshaf,
        'surah': surah,
      };

  factory Track.fromJson(Map<String, dynamic> j) => Track(
        reciter: (j['reciter'] as num?)?.toInt() ?? 0,
        moshaf: (j['moshaf'] as num?)?.toInt() ?? 0,
        surah: (j['surah'] as num?)?.toInt() ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      other is Track &&
      other.reciter == reciter &&
      other.moshaf == moshaf &&
      other.surah == surah;

  @override
  int get hashCode => Object.hash(reciter, moshaf, surah);
}

class TrackProgress {
  final Track track;
  final double position;
  final double duration;
  final bool finished;
  final DateTime updated;

  TrackProgress({
    required this.track,
    required this.position,
    required this.duration,
    required this.finished,
    required this.updated,
  });

  double get fraction {
    if (finished) return 1.0;
    if (duration <= 0) return 0.0;
    return math.min(position / duration, 1.0);
  }

  Map<String, dynamic> toJson() => {
        ...track.toJson(),
        'position': position,
        'duration': duration,
        'finished': finished,
        'updated': updated.toUtc().toIso8601String(),
      };

  factory TrackProgress.fromJson(Map<String, dynamic> j) => TrackProgress(
        track: Track.fromJson(j),
        position: (j['position'] as num?)?.toDouble() ?? 0,
        duration: (j['duration'] as num?)?.toDouble() ?? 0,
        finished: (j['finished'] as bool?) ?? false,
        updated: DateTime.tryParse((j['updated'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}

class Recipe {
  final String name;
  final bool radio;
  final String qaris; // "", "fav", "set"
  final bool known;
  final List<int> reciters;
  final List<int> riwayat;
  final List<int> styles;
  final List<int> surahs;

  const Recipe({
    required this.name,
    this.radio = false,
    this.qaris = '',
    this.known = false,
    this.reciters = const [],
    this.riwayat = const [],
    this.styles = const [],
    this.surahs = const [],
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        if (radio) 'radio': true,
        if (qaris.isNotEmpty) 'qaris': qaris,
        if (known) 'known': true,
        if (reciters.isNotEmpty) 'reciters': reciters,
        if (riwayat.isNotEmpty) 'riwayat': riwayat,
        if (styles.isNotEmpty) 'styles': styles,
        if (surahs.isNotEmpty) 'surahs': surahs,
      };

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        name: (j['name'] as String?) ?? '',
        radio: (j['radio'] as bool?) ?? false,
        qaris: (j['qaris'] as String?) ?? '',
        known: (j['known'] as bool?) ?? false,
        reciters: ((j['reciters'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        riwayat: ((j['riwayat'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        styles: ((j['styles'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        surahs: ((j['surahs'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
      );
}

class HistoryEntry {
  final DateTime time;
  final Track track;
  final int radio;
  final String recipe;

  HistoryEntry({
    required this.time,
    this.track = const Track(reciter: 0, moshaf: 0, surah: 0),
    this.radio = 0,
    this.recipe = '',
  });

  bool get isRadio => radio > 0;

  Map<String, dynamic> toJson() => {
        'time': time.toUtc().toIso8601String(),
        ...track.toJson(),
        if (radio > 0) 'radio': radio,
        if (recipe.isNotEmpty) 'recipe': recipe,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        time: DateTime.tryParse((j['time'] as String?) ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
        track: Track.fromJson(j),
        radio: (j['radio'] as num?)?.toInt() ?? 0,
        recipe: (j['recipe'] as String?) ?? '',
      );
}

class HifzConfig {
  final int from;
  final int to;
  final int each;
  final int times; // 0 = loop forever
  final int gap; // seconds of silence before repeat

  const HifzConfig({
    this.from = 1,
    this.to = 1,
    this.each = 3,
    this.times = 0,
    this.gap = 0,
  });

  HifzConfig copyWith({int? from, int? to, int? each, int? times, int? gap}) =>
      HifzConfig(
        from: from ?? this.from,
        to: to ?? this.to,
        each: each ?? this.each,
        times: times ?? this.times,
        gap: gap ?? this.gap,
      );

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'each': each,
        'times': times,
        'gap': gap,
      };

  factory HifzConfig.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const HifzConfig();
    return HifzConfig(
      from: (j['from'] as num?)?.toInt() ?? 1,
      to: (j['to'] as num?)?.toInt() ?? 1,
      each: (j['each'] as num?)?.toInt() ?? 3,
      times: (j['times'] as num?)?.toInt() ?? 0,
      gap: (j['gap'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppSettings {
  final bool showAll;
  final String sort; // popular, name, updated
  final int rewaya;
  final String repeat; // next, one, off
  final String theme; // mihrab, andalus, lapis, madinah, contrast
  final String recipe;
  final HifzConfig hifz;
  final double speed;
  final String lang;
  final bool arabic;
  final int preloadCount; // upcoming surahs to preload (0..5)
  final int preloadMb; // MB to preload per upcoming surah (1..10)
  final int bufferSec; // playback forward buffer duration in seconds

  const AppSettings({
    this.showAll = false,
    this.sort = 'popular',
    this.rewaya = 0,
    this.repeat = 'next',
    this.theme = 'mihrab',
    this.recipe = '',
    this.hifz = const HifzConfig(),
    this.speed = 1.0,
    this.lang = 'eng',
    this.arabic = false,
    this.preloadCount = 2,
    this.preloadMb = 3,
    this.bufferSec = 50,
  });

  AppSettings copyWith({
    bool? showAll,
    String? sort,
    int? rewaya,
    String? repeat,
    String? theme,
    String? recipe,
    HifzConfig? hifz,
    double? speed,
    String? lang,
    bool? arabic,
    int? preloadCount,
    int? preloadMb,
    int? bufferSec,
  }) =>
      AppSettings(
        showAll: showAll ?? this.showAll,
        sort: sort ?? this.sort,
        rewaya: rewaya ?? this.rewaya,
        repeat: repeat ?? this.repeat,
        theme: theme ?? this.theme,
        recipe: recipe ?? this.recipe,
        hifz: hifz ?? this.hifz,
        speed: speed ?? this.speed,
        lang: lang ?? this.lang,
        arabic: arabic ?? this.arabic,
        preloadCount: preloadCount ?? this.preloadCount,
        preloadMb: preloadMb ?? this.preloadMb,
        bufferSec: bufferSec ?? this.bufferSec,
      );

  Map<String, dynamic> toJson() => {
        'show_all': showAll,
        'sort': sort,
        'rewaya': rewaya,
        'repeat': repeat,
        'theme': theme,
        if (recipe.isNotEmpty) 'recipe': recipe,
        'hifz': hifz.toJson(),
        'speed': speed,
        'lang': lang,
        'arabic': arabic,
        'preload_count': preloadCount,
        'preload_mb': preloadMb,
        'buffer_sec': bufferSec,
      };

  factory AppSettings.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const AppSettings();
    final spd = (j['speed'] as num?)?.toDouble() ?? 1.0;
    final pc = (j['preload_count'] as num?)?.toInt() ?? 2;
    final pm = (j['preload_mb'] as num?)?.toInt() ?? 3;
    final bs = (j['buffer_sec'] as num?)?.toInt() ?? 50;
    return AppSettings(
      showAll: (j['show_all'] as bool?) ?? false,
      sort: (j['sort'] as String?) ?? 'popular',
      rewaya: (j['rewaya'] as num?)?.toInt() ?? 0,
      repeat: (j['repeat'] as String?) ?? 'next',
      theme: (j['theme'] as String?) ?? 'mihrab',
      recipe: (j['recipe'] as String?) ?? '',
      hifz: HifzConfig.fromJson(j['hifz'] as Map<String, dynamic>?),
      speed: spd > 0 ? spd : 1.0,
      lang: ((j['lang'] as String?) ?? '').isEmpty ? 'eng' : j['lang'] as String,
      arabic: (j['arabic'] as bool?) ?? false,
      preloadCount: pc.clamp(0, 5),
      preloadMb: pm.clamp(1, 10),
      bufferSec: bs.clamp(15, 120),
    );
  }
}

/// Pure Dart ayah-repeat state machine matching Go's `internal/ui/ayah.go`.
class RepeatAction {
  final double? seekSec;
  final bool gap;
  final String? endMessage;

  const RepeatAction({this.seekSec, this.gap = false, this.endMessage});
}

class AyahRepeater {
  final HifzConfig config;
  final List<AyahTiming> timings;
  double durationSec;
  int ayah;
  int playCount = 1;
  int round = 1;
  bool seeking = false;
  bool gapping = false;
  int _waited = 0;

  AyahRepeater({
    required this.config,
    required this.timings,
    this.durationSec = 0,
  }) : ayah = config.from;

  (double, double) span(int a) {
    final idx = timings.indexWhere((t) => t.ayah == a);
    if (idx < 0) return (0, 0);
    final s = timings[idx].startMs / 1000.0;
    var e = timings[idx].endMs / 1000.0;
    if (durationSec > 0) {
      e = math.min(e, math.max(0, durationSec - 0.3));
    }
    return (s, e);
  }

  static int ayahAt(List<AyahTiming> timings, double posSec) {
    for (final a in timings) {
      if (posSec >= a.startMs / 1000.0 && posSec < a.endMs / 1000.0) {
        return a.ayah;
      }
    }
    return -1;
  }

  RepeatAction onPosition(double posSec) {
    if (gapping) return const RepeatAction();
    final (s, e) = span(ayah);
    if (seeking) {
      _waited++;
      if ((posSec < s - 0.5 || posSec >= math.min(s + 1.5, e - 0.1)) &&
          _waited < 100) {
        return const RepeatAction();
      }
      seeking = false;
      _waited = 0;
    }
    if (posSec < s - 1.0 || posSec > e + 1.0) {
      final a = ayahAt(timings, posSec);
      if (a < config.from || a > config.to) {
        return const RepeatAction(endMessage: 'Ayah repeat off');
      }
      ayah = a;
      playCount = 1;
      return const RepeatAction();
    }
    if (posSec < e - 0.08) return const RepeatAction();

    if (playCount < config.each) {
      playCount++;
    } else if (ayah < config.to) {
      ayah++;
      playCount = 1;
      final (ns, _) = span(ayah);
      if ((ns - e).abs() < 0.3) return const RepeatAction();
      seeking = true;
      return RepeatAction(seekSec: ns);
    } else if (config.times == 0 || round < config.times) {
      round++;
      ayah = config.from;
      playCount = 1;
    } else {
      return const RepeatAction(endMessage: 'Ayah repeat finished');
    }
    final (ns, _) = span(ayah);
    seeking = true;
    return RepeatAction(seekSec: ns, gap: config.gap > 0);
  }

  String get statusLabel {
    var out = 'Ayah $ayah/${config.to}';
    if (config.each > 1) out += ' · $playCount of ${config.each}';
    if (config.times == 0) {
      out += ' · round $round, looping';
    } else if (config.times > 1) {
      out += ' · round $round of ${config.times}';
    }
    return out;
  }
}

/// Built-in random recipes matching Go's `internal/ui/random.go`.
List<int> _span(int a, int b) => [for (var i = a; i <= b; i++) i];

const dailySurahs = [18, 32, 36, 56, 67];

final List<Recipe> builtinRecipes = [
  const Recipe(name: 'Anything', known: true, riwayat: [1], styles: [1]),
  const Recipe(name: 'Favorite qaris', qaris: 'fav'),
  Recipe(name: 'Short surahs', known: true, riwayat: [1], surahs: _span(78, 114)),
  const Recipe(name: 'Daily surahs', known: true, surahs: dailySurahs),
  const Recipe(name: 'Mujawwad', styles: [2]),
  const Recipe(name: 'Random radio', radio: true),
  const Recipe(name: 'Favorite radios', radio: true, qaris: 'fav'),
];
