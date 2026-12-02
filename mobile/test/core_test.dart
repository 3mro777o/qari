import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qari_mobile/core/api.dart';
import 'package:qari_mobile/core/models.dart';
import 'package:qari_mobile/core/norm.dart';
import 'package:qari_mobile/core/store.dart';
import 'package:qari_mobile/ui/themes.dart';

void main() {
  group('Norm', () {
    test('folds Arabic diacritics and letter variants', () {
      expect(Norm.fold('الْعَفَاسِيّ'), Norm.fold('العفاسي'));
      expect(Norm.fold('أحمد'), Norm.fold('احمد'));
      expect(Norm.fold('البقرة'), Norm.fold('البقره'));
      expect(Norm.match(Norm.fold('عبد الباسط عبد الصمد'), 'عبدالباسط'), isTrue);
      expect(Norm.match(Norm.fold('Mishary Al-Afasy'), 'alafasy'), isTrue);
    });
  });

  group('Moshaf & Timing matching', () {
    test('builds padded surah URL and matches timing read URLs', () {
      final mo = Moshaf(
        id: 1,
        name: 'Hafs',
        rewayaId: 1,
        server: 'https://server8.mp3quran.net/afs/',
        surahTotal: 114,
        moshafType: 11,
        surahList: '1,2,114',
      );
      expect(mo.surahUrl(2), 'https://server8.mp3quran.net/afs/002.mp3');
      expect(mo.surahSet, {1, 2, 114});

      final reads = [
        TimingRead(id: 42, folderUrl: 'http://www.server8.mp3quran.net/afs'),
      ];
      expect(QariApi.readFor(reads, mo), 42);
    });
  });

  group('AyahRepeater', () {
    final timings = [
      AyahTiming(ayah: 1, startMs: 0, endMs: 5000),
      AyahTiming(ayah: 2, startMs: 5000, endMs: 10000),
      AyahTiming(ayah: 3, startMs: 10000, endMs: 15000),
    ];

    test('repeats each ayah N times then loops range', () {
      final rep = AyahRepeater(
        config: const HifzConfig(from: 1, to: 2, each: 2, times: 1, gap: 2),
        timings: timings,
        durationSec: 20,
      );
      // Mid-ayah 1: no action
      expect(rep.onPosition(2.0).seekSec, isNull);
      // End of ayah 1 (play 1 -> 2): seeks back to ayah 1 with gap
      final a1 = rep.onPosition(4.95);
      expect(a1.seekSec, 0.0);
      expect(a1.gap, isTrue);
      expect(rep.playCount, 2);

      // Seek lands
      rep.onPosition(0.1);
      // End of ayah 1 (play 2 -> ayah 2): contiguous so no seek needed
      final a2 = rep.onPosition(4.95);
      expect(a2.seekSec, isNull);
      expect(rep.ayah, 2);
      expect(rep.playCount, 1);

      // End of ayah 2 (play 1 -> 2)
      final a3 = rep.onPosition(9.95);
      expect(a3.seekSec, 5.0);
      rep.onPosition(5.1);

      // End of ayah 2 (play 2, round 1 of 1) -> finished
      final done = rep.onPosition(9.95);
      expect(done.endMessage, 'Ayah repeat finished');
    });

    test('stops when listener seeks outside range', () {
      final rep = AyahRepeater(
        config: const HifzConfig(from: 1, to: 2, each: 2, times: 0),
        timings: timings,
      );
      final act = rep.onPosition(12.0);
      expect(act.endMessage, 'Ayah repeat off');
    });
  });

  group('QariStore', () {
    test('persists favorites, progress, history, settings, and recipes', () async {
      final dir = await Directory.systemTemp.createTemp('qari_store_test');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/state.json');

      final s1 = QariStore(file);
      s1.toggleFavorite(102);
      s1.toggleFavRadio(7);
      const tr = Track(reciter: 102, moshaf: 1, surah: 18);
      s1.setProgress(tr, 120, 600, false);
      s1.logHistory(HistoryEntry(time: DateTime.now().toUtc(), track: tr));
      s1.recipes.add(const Recipe(name: 'My Juz', surahs: [78, 79]));
      s1.settings = s1.settings.copyWith(theme: 'lapis', speed: 1.25, arabic: true);
      await s1.save();

      final s2 = QariStore(file);
      await s2.load();
      expect(s2.favorites, {102});
      expect(s2.favRadios, {7});
      expect(s2.last, tr);
      expect(s2.progress[tr.key]?.position, 120);
      expect(s2.history.length, 1);
      expect(s2.recipes.single.name, 'My Juz');
      expect(s2.settings.theme, 'lapis');
      expect(s2.settings.speed, 1.25);
      expect(s2.settings.arabic, isTrue);
    });
  });

  group('Themes', () {
    test('all 5 qari themes exist and resolve', () {
      expect(qariPalettes.length, 5);
      for (final id in ['mihrab', 'andalus', 'lapis', 'madinah', 'contrast']) {
        expect(paletteById(id).id, id);
      }
      expect(paletteById('unknown').id, 'mihrab');
    });
  });
}
