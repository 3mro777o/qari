import 'dart:convert';
import 'dart:io';

import 'models.dart';

class QariStore {
  static const historyMax = 200;

  final File file;
  final Set<int> favorites = {};
  final Set<int> favRadios = {};
  final Map<String, TrackProgress> progress = {};
  final Map<int, int> plays = {};
  Track? last;
  AppSettings settings = const AppSettings();
  final List<Recipe> recipes = [];
  final List<HistoryEntry> history = [];

  QariStore(this.file);

  Future<void> load() async {
    if (!await file.exists()) return;
    try {
      final decoded = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      favorites
        ..clear()
        ..addAll(_parseIdMap(decoded['favorites']));
      favRadios
        ..clear()
        ..addAll(_parseIdMap(decoded['favorite_radios']));

      progress.clear();
      final progMap = decoded['progress'] as Map<String, dynamic>?;
      progMap?.forEach((k, v) {
        if (v is Map<String, dynamic>) {
          progress[k] = TrackProgress.fromJson(v);
        }
      });

      plays.clear();
      final playsMap = decoded['plays'] as Map<String, dynamic>?;
      playsMap?.forEach((k, v) {
        final id = int.tryParse(k);
        if (id != null && v is num) plays[id] = v.toInt();
      });

      last = decoded['last'] is Map<String, dynamic>
          ? Track.fromJson(decoded['last'] as Map<String, dynamic>)
          : null;
      settings = AppSettings.fromJson(decoded['settings'] as Map<String, dynamic>?);

      recipes
        ..clear()
        ..addAll(((decoded['recipes'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Recipe.fromJson));

      history
        ..clear()
        ..addAll(((decoded['history'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(HistoryEntry.fromJson));
    } catch (_) {
      // Corrupt state file: start clean rather than crashing.
    }
  }

  static Set<int> _parseIdMap(dynamic raw) {
    final out = <int>{};
    if (raw is Map<String, dynamic>) {
      raw.forEach((k, v) {
        final id = int.tryParse(k);
        if (id != null && v == true) out.add(id);
      });
    }
    return out;
  }

  Future<void> save() async {
    await file.parent.create(recursive: true);
    final payload = {
      'favorites': {for (final id in favorites) '$id': true},
      'favorite_radios': {for (final id in favRadios) '$id': true},
      'progress': {for (final e in progress.entries) e.key: e.value.toJson()},
      'plays': {for (final e in plays.entries) '${e.key}': e.value},
      if (last != null) 'last': last!.toJson(),
      'settings': settings.toJson(),
      if (recipes.isNotEmpty) 'recipes': recipes.map((r) => r.toJson()).toList(),
      if (history.isNotEmpty) 'history': history.map((h) => h.toJson()).toList(),
    };
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(const JsonEncoder.withIndent('  ').convert(payload));
    await tmp.rename(file.path);
  }

  bool toggleFavorite(int reciterId) {
    final added = favorites.add(reciterId);
    if (!added) favorites.remove(reciterId);
    return added;
  }

  bool toggleFavRadio(int radioId) {
    final added = favRadios.add(radioId);
    if (!added) favRadios.remove(radioId);
    return added;
  }

  void setProgress(Track track, double pos, double dur, bool finished) {
    progress[track.key] = TrackProgress(
      track: track,
      position: pos,
      duration: dur,
      finished: finished,
      updated: DateTime.now().toUtc(),
    );
    last = track;
  }

  void forget(Track track) {
    progress.remove(track.key);
    if (last == track) last = null;
  }

  void recordPlay(int reciterId) {
    plays[reciterId] = (plays[reciterId] ?? 0) + 1;
  }

  void logHistory(HistoryEntry entry) {
    if (history.isNotEmpty) {
      final prev = history.last;
      if (prev.track == entry.track && prev.radio == entry.radio) {
        history[history.length - 1] = entry;
        return;
      }
    }
    history.add(entry);
    if (history.length > historyMax) {
      history.removeRange(0, history.length - historyMax);
    }
  }

  List<TrackProgress> recentProgress() {
    final list = progress.values
        .where((p) => !p.finished && p.position >= 5)
        .toList()
      ..sort((a, b) => b.updated.compareTo(a.updated));
    return list;
  }
}
