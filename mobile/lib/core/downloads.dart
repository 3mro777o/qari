import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class DownloadTask {
  final Track track;
  final String url;
  double progress; // 0..1, or -1 if indeterminate
  bool cancelled = false;
  http.Client? _client;

  DownloadTask({required this.track, required this.url, this.progress = 0});
}

class DownloadedItem {
  final Track track;
  final File file;
  final int bytes;

  DownloadedItem({required this.track, required this.file, required this.bytes});
}

class DownloadManager extends ChangeNotifier {
  final Directory rootDir;
  final Map<String, DownloadTask> active = {};
  final Map<String, DownloadedItem> completed = {};

  DownloadManager(this.rootDir);

  File fileFor(Track track) => File(
        '${rootDir.path}/${track.reciter}/${track.moshaf}/${track.surah.toString().padLeft(3, '0')}.mp3',
      );

  bool isDownloaded(Track track) => completed.containsKey(track.key);
  bool isDownloading(Track track) => active.containsKey(track.key);
  double? progressOf(Track track) => active[track.key]?.progress;

  String? localPath(Track track) {
    final item = completed[track.key];
    if (item != null && item.file.existsSync()) return item.file.path;
    return null;
  }

  Future<void> scan() async {
    completed.clear();
    if (!await rootDir.exists()) return;
    await for (final entity in rootDir.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.mp3')) continue;
      final rel = entity.path.substring(rootDir.path.length + 1);
      final parts = rel.split(Platform.pathSeparator);
      if (parts.length != 3) continue;
      final rec = int.tryParse(parts[0]);
      final mo = int.tryParse(parts[1]);
      final su = int.tryParse(parts[2].replaceAll('.mp3', ''));
      if (rec == null || mo == null || su == null) continue;
      final tr = Track(reciter: rec, moshaf: mo, surah: su);
      final stat = await entity.stat();
      completed[tr.key] = DownloadedItem(track: tr, file: entity, bytes: stat.size);
    }
    notifyListeners();
  }

  Future<void> download(Track track, String url) async {
    if (isDownloaded(track) || isDownloading(track)) return;
    final task = DownloadTask(track: track, url: url);
    active[track.key] = task;
    notifyListeners();

    final dest = fileFor(track);
    final part = File('${dest.path}.part');
    final client = http.Client();
    task._client = client;

    try {
      await dest.parent.create(recursive: true);
      final req = http.Request('GET', Uri.parse(url));
      final resp = await client.send(req);
      if (resp.statusCode != 200) {
        throw HttpException('Download HTTP ${resp.statusCode}');
      }
      final total = resp.contentLength ?? -1;
      var received = 0;
      final sink = part.openWrite();
      var lastNotify = DateTime.now();

      await for (final chunk in resp.stream) {
        if (task.cancelled) {
          await sink.close();
          if (await part.exists()) await part.delete();
          return;
        }
        sink.add(chunk);
        received += chunk.length;
        task.progress = total > 0 ? received / total : -1;
        final now = DateTime.now();
        if (now.difference(lastNotify).inMilliseconds > 150) {
          lastNotify = now;
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();
      await part.rename(dest.path);
      final stat = await dest.stat();
      completed[track.key] = DownloadedItem(track: track, file: dest, bytes: stat.size);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    } finally {
      client.close();
      active.remove(track.key);
      notifyListeners();
    }
  }

  void cancel(Track track) {
    final task = active[track.key];
    if (task != null) {
      task.cancelled = true;
      task._client?.close();
      active.remove(track.key);
      notifyListeners();
    }
  }

  Future<void> delete(Track track) async {
    cancel(track);
    final f = fileFor(track);
    if (await f.exists()) await f.delete();
    completed.remove(track.key);
    notifyListeners();
  }
}
