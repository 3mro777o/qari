import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class PreloadEntry {
  final Track track;
  final String url;
  final File file;
  int cachedBytes;
  int? totalBytes;
  bool complete;
  bool loading;

  PreloadEntry({
    required this.track,
    required this.url,
    required this.file,
    this.cachedBytes = 0,
    this.totalBytes,
    this.complete = false,
    this.loading = false,
  });

  bool get ready => cachedBytes > 0;
}

/// Preloads the first N MB of upcoming surahs so skipping to Next is instant.
///
/// - If an entire surah fits within the preload budget, playback uses `Uri.file`
///   directly (zero network latency).
/// - If the surah is larger than the budget, a tiny loopback HTTP proxy serves
///   the cached prefix immediately and seamlessly streams the remainder via
///   HTTP Range requests.
class TrackPreloader extends ChangeNotifier {
  final Directory cacheDir;
  final http.Client _client;
  final Map<String, PreloadEntry> _entries = {};
  final Set<String> _wantedKeys = {};
  int _generation = 0;

  HttpServer? _proxy;
  int? _proxyPort;

  TrackPreloader(this.cacheDir, {http.Client? client})
      : _client = client ?? http.Client();

  PreloadEntry? entryOf(Track track) => _entries[track.key];

  bool isReady(Track track) => _entries[track.key]?.ready ?? false;

  bool isLoading(Track track) => _entries[track.key]?.loading ?? false;

  int cachedBytesOf(Track track) => _entries[track.key]?.cachedBytes ?? 0;

  File _fileFor(Track track) {
    final safe = '${track.reciter}_${track.moshaf}_${track.surah}.mp3';
    return File('${cacheDir.path}/$safe');
  }

  /// Resolves the best playback URI for [track]:
  /// 1. Full local file if completely preloaded.
  /// 2. Loopback proxy URI if partially preloaded (instant start + seamless stream).
  /// 3. Remote [url] otherwise.
  Future<Uri> resolveUri(Track track, String url) async {
    final entry = _entries[track.key];
    if (entry == null || !entry.ready || !await entry.file.exists()) {
      return Uri.parse(url);
    }
    if (entry.complete) {
      return Uri.file(entry.file.path);
    }
    await _ensureProxy();
    if (_proxyPort == null) return Uri.parse(url);
    final key = Uri.encodeQueryComponent(track.key);
    return Uri.parse('http://127.0.0.1:$_proxyPort/track?k=$key');
  }

  /// Preloads up to [maxBytes] for each `(track, url)` in [targets],
  /// sequentially so bandwidth focuses on the immediate next track first.
  Future<void> preloadQueue(
    List<(Track, String)> targets, {
    required int maxBytes,
    Track? keepCurrent,
  }) async {
    final gen = ++_generation;
    _wantedKeys
      ..clear()
      ..addAll(targets.map((t) => t.$1.key));
    if (keepCurrent != null) _wantedKeys.add(keepCurrent.key);

    await _prune();
    if (maxBytes <= 0 || targets.isEmpty) return;

    await cacheDir.create(recursive: true);

    for (final (track, url) in targets) {
      if (gen != _generation) return;
      final existing = _entries[track.key];
      if (existing != null &&
          (existing.complete || existing.cachedBytes >= maxBytes) &&
          await existing.file.exists()) {
        continue;
      }
      await _fetchPrefix(track, url, maxBytes, gen);
    }
  }

  Future<void> _fetchPrefix(
    Track track,
    String url,
    int maxBytes,
    int gen,
  ) async {
    final file = _fileFor(track);
    final entry = PreloadEntry(
      track: track,
      url: url,
      file: file,
      loading: true,
    );
    _entries[track.key] = entry;
    notifyListeners();

    IOSink? sink;
    try {
      final req = http.Request('GET', Uri.parse(url));
      req.headers['Range'] = 'bytes=0-${maxBytes - 1}';
      final res = await _client.send(req).timeout(const Duration(seconds: 20));
      if (gen != _generation) {
        unawaited(res.stream.drain<void>().catchError((_) {}));
        entry.loading = false;
        notifyListeners();
        return;
      }
      if (res.statusCode != 200 && res.statusCode != 206) {
        entry.loading = false;
        _entries.remove(track.key);
        notifyListeners();
        return;
      }

      // Parse total length from Content-Range or Content-Length.
      int? total;
      final cr = res.headers['content-range'];
      if (cr != null) {
        final slash = cr.lastIndexOf('/');
        if (slash > 0) total = int.tryParse(cr.substring(slash + 1).trim());
      } else if (res.statusCode == 200) {
        total = res.contentLength;
      }
      entry.totalBytes = total;

      final part = File('${file.path}.part');
      sink = part.openWrite();
      var written = 0;

      await for (final chunk in res.stream) {
        if (gen != _generation) break;
        final remaining = maxBytes - written;
        if (remaining <= 0) break;
        if (chunk.length <= remaining) {
          sink.add(chunk);
          written += chunk.length;
        } else {
          sink.add(chunk.sublist(0, remaining));
          written += remaining;
          break;
        }
      }
      await sink.close();
      sink = null;

      if (gen != _generation || written == 0) {
        if (await part.exists()) await part.delete();
        entry.loading = false;
        if (!_wantedKeys.contains(track.key)) _entries.remove(track.key);
        notifyListeners();
        return;
      }

      await part.rename(file.path);
      entry.cachedBytes = written;
      entry.complete = (total != null && written >= total) ||
          (res.statusCode == 200 && written < maxBytes);
      entry.loading = false;
      notifyListeners();
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      entry.loading = false;
      if (entry.cachedBytes == 0) _entries.remove(track.key);
      notifyListeners();
    }
  }

  Future<void> _prune() async {
    final staleKeys = _entries.keys
        .where((k) => !_wantedKeys.contains(k))
        .toList();
    for (final k in staleKeys) {
      final e = _entries.remove(k);
      if (e != null) {
        try {
          if (await e.file.exists()) await e.file.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> clearAll() async {
    _generation++;
    _wantedKeys.clear();
    final all = _entries.values.toList();
    _entries.clear();
    for (final e in all) {
      try {
        if (await e.file.exists()) await e.file.delete();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _ensureProxy() async {
    if (_proxy != null) return;
    try {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _proxy = server;
      _proxyPort = server.port;
      server.listen(_handleProxyRequest);
    } catch (_) {
      _proxy = null;
      _proxyPort = null;
    }
  }

  Future<void> _handleProxyRequest(HttpRequest request) async {
    final key = request.uri.queryParameters['k'];
    final entry = key != null ? _entries[key] : null;
    if (entry == null || !await entry.file.exists()) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final total = entry.totalBytes;
    final cached = entry.cachedBytes;

    // Parse optional Range header: bytes=start-end
    var start = 0;
    int? end;
    final rangeHdr = request.headers.value(HttpHeaders.rangeHeader);
    final hasRange = rangeHdr != null && rangeHdr.startsWith('bytes=');
    if (hasRange) {
      final spec = rangeHdr.substring(6).split(',').first.trim();
      final dash = spec.indexOf('-');
      if (dash >= 0) {
        final sStr = spec.substring(0, dash).trim();
        final eStr = spec.substring(dash + 1).trim();
        if (sStr.isNotEmpty) start = int.tryParse(sStr) ?? 0;
        if (eStr.isNotEmpty) end = int.tryParse(eStr);
      }
    }

    final effectiveEnd = end ?? (total != null ? total - 1 : null);

    request.response.headers.set(HttpHeaders.contentTypeHeader, 'audio/mpeg');
    request.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');

    if (hasRange && total != null && effectiveEnd != null) {
      request.response.statusCode = HttpStatus.partialContent;
      request.response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-$effectiveEnd/$total',
      );
      request.response.headers.contentLength = (effectiveEnd - start) + 1;
    } else if (total != null && start == 0) {
      request.response.statusCode = HttpStatus.ok;
      request.response.headers.contentLength = total;
    } else {
      request.response.statusCode = hasRange
          ? HttpStatus.partialContent
          : HttpStatus.ok;
    }

    try {
      // 1. Serve cached prefix portion if requested range overlaps [0, cached).
      var cursor = start;
      if (cursor < cached) {
        final localEnd = effectiveEnd != null && effectiveEnd < cached - 1
            ? effectiveEnd + 1
            : cached;
        await request.response.addStream(entry.file.openRead(cursor, localEnd));
        cursor = localEnd;
      }

      // 2. Stream remaining bytes from upstream if needed.
      if (effectiveEnd == null || cursor <= effectiveEnd) {
        final upReq = http.Request('GET', Uri.parse(entry.url));
        upReq.headers['Range'] = effectiveEnd != null
            ? 'bytes=$cursor-$effectiveEnd'
            : 'bytes=$cursor-';
        final upRes = await _client.send(upReq);
        if (upRes.statusCode == 200 || upRes.statusCode == 206) {
          await request.response.addStream(upRes.stream);
        }
      }
    } catch (_) {
      // Client disconnected or aborted seek; ignore cleanly.
    } finally {
      try {
        await request.response.close();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_proxy?.close(force: true));
    _client.close();
    super.dispose();
  }
}
