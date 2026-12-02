import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'models.dart';
import 'norm.dart';

class QariApi {
  static const baseUrl = 'https://mp3quran.net/api/v3/';
  static const cacheTtl = Duration(hours: 24);

  final http.Client httpClient;
  final Directory cacheDir;
  bool offline = false;

  QariApi({required this.cacheDir, http.Client? client})
      : httpClient = client ?? http.Client();

  String _cacheKey(String endpoint, Map<String, String> query) {
    final parts = [endpoint];
    final sortedKeys = query.keys.toList()..sort();
    for (final k in sortedKeys) {
      parts.add('$k-${query[k]}');
    }
    return parts.join('_').replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  }

  Future<String> _get(String endpoint, [Map<String, String> query = const {}]) async {
    final file = File('${cacheDir.path}/${_cacheKey(endpoint, query)}.json');
    if (await file.exists()) {
      final stat = await file.stat();
      if (DateTime.now().difference(stat.modified) < cacheTtl) {
        return file.readAsString();
      }
    }
    try {
      final uri = Uri.parse('$baseUrl$endpoint')
          .replace(queryParameters: query.isEmpty ? null : query);
      final resp = await httpClient.get(uri).timeout(const Duration(seconds: 20));
      if (resp.statusCode != 200) {
        throw HttpException('$endpoint: HTTP ${resp.statusCode}');
      }
      final body = utf8.decode(resp.bodyBytes);
      // Validate JSON before caching
      jsonDecode(body);
      await cacheDir.create(recursive: true);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(body);
      await tmp.rename(file.path);
      return body;
    } catch (e) {
      if (await file.exists()) {
        offline = true;
        return file.readAsString();
      }
      rethrow;
    }
  }

  Future<List<dynamic>> _getListField(
    String endpoint,
    String field, [
    String lang = '',
  ]) async {
    final body = await _get(endpoint, lang.isEmpty ? const {} : {'language': lang});
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    return (decoded[field] as List?) ?? const [];
  }

  Future<List<LanguageOption>> languages() async {
    final list = await _getListField('languages', 'language');
    return list
        .map((e) => LanguageOption.fromJson(e as Map<String, dynamic>))
        .where((l) => l.locale.isNotEmpty)
        .toList();
  }

  Future<List<TimingRead>> timingReads() async {
    final body = await _get('ayat_timing/reads');
    final list = (jsonDecode(body) as List?) ?? const [];
    return list
        .map((e) => TimingRead.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<AyahTiming>> ayahTimings(int readId, int surah) async {
    final body = await _get('ayat_timing', {
      'read': readId.toString(),
      'surah': surah.toString(),
    });
    final list = (jsonDecode(body) as List?) ?? const [];
    final out = list
        .map((e) => AyahTiming.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.ayah.compareTo(b.ayah));
    return out;
  }

  static int readFor(List<TimingRead> reads, Moshaf mo) {
    if (mo.server.isEmpty) return 0;
    String key(String u) {
      var s = u.toLowerCase().trim();
      while (s.endsWith('/')) {
        s = s.substring(0, s.length - 1);
      }
      if (s.startsWith('https://')) s = s.substring(8);
      if (s.startsWith('http://')) s = s.substring(7);
      if (s.startsWith('www.')) s = s.substring(4);
      return s;
    }

    final target = key(mo.server);
    for (final r in reads) {
      if (key(r.folderUrl) == target) return r.id;
    }
    return 0;
  }

  static String _clean(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

  Future<Map<int, ({int listens, bool known})>> _loadPopularity() async {
    try {
      final raw = await rootBundle.loadString('assets/popular.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final recs = (decoded['reciters'] as Map<String, dynamic>?) ?? const {};
      final out = <int, ({int listens, bool known})>{};
      recs.forEach((k, v) {
        final id = int.tryParse(k);
        if (id != null && v is Map<String, dynamic>) {
          out[id] = (
            listens: (v['listens'] as num?)?.toInt() ?? 0,
            known: (v['known'] as bool?) ?? false,
          );
        }
      });
      return out;
    } catch (_) {
      return const {};
    }
  }

  Future<Catalog> loadCatalog(String lang) async {
    offline = false;
    final langs = <String>['eng', 'ar'];
    if (lang.isNotEmpty && !langs.contains(lang)) langs.add(lang);

    final recitersByLang = <String, List<Map<String, dynamic>>>{};
    final suwarByLang = <String, List<Map<String, dynamic>>>{};
    var riwayatRaw = <dynamic>[];
    var radiosRaw = <dynamic>[];
    Object? firstErr;

    final futures = <Future<void>>[];
    for (final l in langs) {
      futures.add(() async {
        try {
          final list = await _getListField('reciters', 'reciters', l);
          recitersByLang[l] = list.cast<Map<String, dynamic>>();
        } catch (e) {
          firstErr ??= e;
        }
      }());
      futures.add(() async {
        try {
          final list = await _getListField('suwar', 'suwar', l);
          suwarByLang[l] = list.cast<Map<String, dynamic>>();
        } catch (e) {
          firstErr ??= e;
        }
      }());
    }
    futures.add(() async {
      try {
        riwayatRaw = await _getListField('riwayat', 'riwayat', lang);
      } catch (e) {
        firstErr ??= e;
      }
    }());
    futures.add(() async {
      try {
        radiosRaw = await _getListField('radios', 'radios', lang);
      } catch (e) {
        firstErr ??= e;
      }
    }());

    final popFuture = _loadPopularity();
    await Future.wait(futures);
    final pop = await popFuture;

    if ((recitersByLang['eng'] ?? const []).isEmpty ||
        (suwarByLang['eng'] ?? const []).isEmpty) {
      throw firstErr ?? Exception('Failed to load catalog');
    }

    final display = ((recitersByLang[lang] ?? const []).isNotEmpty &&
            (suwarByLang[lang] ?? const []).isNotEmpty)
        ? lang
        : 'eng';

    final recNames = <int, List<String>>{};
    final recArabic = <int, String>{};
    for (final l in langs) {
      for (final r in recitersByLang[l] ?? const <Map<String, dynamic>>[]) {
        final id = (r['id'] as num?)?.toInt() ?? 0;
        final name = (r['name'] as String?) ?? '';
        recNames.putIfAbsent(id, () => []).add(name);
        if (l == 'ar') recArabic[id] = _clean(name);
      }
    }

    final reciters = <ReciterEntry>[];
    for (final r in recitersByLang[display]!) {
      final id = (r['id'] as num?)?.toInt() ?? 0;
      final moshafList = ((r['moshaf'] as List?) ?? const [])
          .map((m) => Moshaf.fromJson(m as Map<String, dynamic>))
          .toList();
      final p = pop[id];
      reciters.add(ReciterEntry(
        id: id,
        name: _clean((r['name'] as String?) ?? ''),
        arabic: recArabic[id] ?? '',
        search: Norm.fold((recNames[id] ?? const []).join(' ')),
        date: (r['date'] as String?) ?? '',
        moshaf: moshafList,
        complete: moshafList.any((m) => m.surahTotal >= 114),
        listens: p?.listens ?? 0,
        known: p?.known ?? false,
      ));
    }

    final surahNames = <int, List<String>>{};
    final surahArabic = <int, String>{};
    for (final l in langs) {
      for (final s in suwarByLang[l] ?? const <Map<String, dynamic>>[]) {
        final id = (s['id'] as num?)?.toInt() ?? 0;
        final name = (s['name'] as String?) ?? '';
        surahNames.putIfAbsent(id, () => []).add(name);
        if (l == 'ar') surahArabic[id] = _clean(name);
      }
    }

    final surahMap = <int, SurahEntry>{};
    for (final s in suwarByLang[display]!) {
      final id = (s['id'] as num?)?.toInt() ?? 0;
      if (id < 1 || id > 114) continue;
      surahMap[id] = SurahEntry(
        id: id,
        name: _clean((s['name'] as String?) ?? ''),
        arabic: surahArabic[id] ?? '',
        search: Norm.fold((surahNames[id] ?? const []).join(' ')),
        makkia: (s['makkia'] as num?)?.toInt() ?? 0,
        startPage: (s['start_page'] as num?)?.toInt() ?? 0,
        endPage: (s['end_page'] as num?)?.toInt() ?? 0,
      );
    }
    final surahs = [
      for (var i = 1; i <= 114; i++)
        surahMap[i] ??
            SurahEntry(
              id: i,
              name: 'Surah $i',
              arabic: '',
              search: '$i',
              makkia: 0,
              startPage: 0,
              endPage: 0,
            ),
    ];

    final riwayat = <int, String>{};
    for (final r in riwayatRaw) {
      if (r is Map<String, dynamic>) {
        final id = (r['id'] as num?)?.toInt() ?? 0;
        riwayat[id] = _clean((r['name'] as String?) ?? '');
      }
    }

    final radios = <RadioStation>[];
    for (final r in radiosRaw) {
      if (r is Map<String, dynamic>) {
        final name = _clean((r['name'] as String?) ?? '');
        final url = (r['url'] as String?) ?? '';
        if (url.isEmpty) continue;
        radios.add(RadioStation(
          id: (r['id'] as num?)?.toInt() ?? 0,
          name: name,
          url: url,
          search: Norm.fold(name),
        ));
      }
    }

    return Catalog(
      lang: display,
      reciters: reciters,
      surahs: surahs,
      riwayat: riwayat,
      radios: radios,
    );
  }
}
