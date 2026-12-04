import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qari_mobile/core/api.dart';
import 'package:qari_mobile/core/downloads.dart';
import 'package:qari_mobile/core/models.dart';
import 'package:qari_mobile/core/norm.dart';
import 'package:qari_mobile/core/player.dart';
import 'package:qari_mobile/core/store.dart';
import 'package:qari_mobile/main.dart';
import 'package:qari_mobile/ui/screens/settings_screen.dart';
import 'package:qari_mobile/ui/themes.dart';
import 'package:qari_mobile/ui/widgets/player_bar.dart';

QariAppController _makeSeededController(Directory dir) {
  final ctrl = QariAppController();
  ctrl.api = QariApi(cacheDir: Directory('${dir.path}/cache'));
  ctrl.store = QariStore(File('${dir.path}/state.json'));
  ctrl.downloads = DownloadManager(Directory('${dir.path}/downloads'));
  ctrl.loading = false;

  final m1 = Moshaf(
    id: 1,
    name: 'Hafs A\'n Assem - Murattal',
    rewayaId: 1,
    server: 'https://server8.mp3quran.net/afs/',
    surahTotal: 114,
    moshafType: 11,
    surahList: '1,2,18,36,67,112,113,114',
  );
  final m2 = Moshaf(
    id: 2,
    name: 'Hafs A\'n Assem - Mujawwad',
    rewayaId: 1,
    server: 'https://server7.mp3quran.net/basit/',
    surahTotal: 114,
    moshafType: 12,
    surahList: '1,2,18,36,67',
  );

  final reciters = [
    ReciterEntry(
      id: 102,
      name: 'Mishary Rashid Alafasy',
      arabic: 'مشاري راشد العفاسي',
      search: Norm.fold('Mishary Rashid Alafasy مشاري راشد العفاسي'),
      date: '2026-01-01',
      moshaf: [m1],
      complete: true,
      listens: 990000,
      known: true,
    ),
    ReciterEntry(
      id: 51,
      name: 'Abdul Basit Abdus Samad',
      arabic: 'عبد الباسط عبد الصمد',
      search: Norm.fold('Abdul Basit Abdus Samad عبد الباسط عبد الصمد'),
      date: '2026-01-01',
      moshaf: [m2],
      complete: true,
      listens: 850000,
      known: true,
    ),
  ];

  final surahs = [
    SurahEntry(
      id: 1,
      name: 'Al-Fatihah',
      arabic: 'الفاتحة',
      search: Norm.fold('1 Al-Fatihah الفاتحة'),
      makkia: 1,
      startPage: 1,
      endPage: 1,
    ),
    SurahEntry(
      id: 2,
      name: 'Al-Baqarah',
      arabic: 'البقرة',
      search: Norm.fold('2 Al-Baqarah البقرة'),
      makkia: 0,
      startPage: 2,
      endPage: 49,
    ),
    SurahEntry(
      id: 18,
      name: 'Al-Kahf',
      arabic: 'الكهف',
      search: Norm.fold('18 Al-Kahf الكهف'),
      makkia: 1,
      startPage: 293,
      endPage: 304,
    ),
    SurahEntry(
      id: 67,
      name: 'Al-Mulk',
      arabic: 'الملك',
      search: Norm.fold('67 Al-Mulk الملك'),
      makkia: 1,
      startPage: 562,
      endPage: 564,
    ),
  ];

  final radios = [
    RadioStation(
      id: 7,
      name: 'Main Quran Radio — Cairo',
      url: 'https://example.com/radio.mp3',
      search: Norm.fold('Main Quran Radio Cairo'),
    ),
  ];

  ctrl.catalog = Catalog(
    lang: 'eng',
    reciters: reciters,
    surahs: surahs,
    riwayat: const {1: 'Hafs A\'n Assem'},
    radios: radios,
  );

  const tr1 = Track(reciter: 102, moshaf: 1, surah: 18);
  const tr2 = Track(reciter: 51, moshaf: 2, surah: 67);
  ctrl.store.toggleFavorite(102);
  ctrl.store.toggleFavorite(51);
  ctrl.store.toggleFavRadio(7);
  ctrl.store.setProgress(tr1, 420, 1200, false);
  ctrl.store.setProgress(tr2, 180, 600, false);
  ctrl.store.plays[102] = 14;
  ctrl.store.plays[51] = 8;
  ctrl.store.logHistory(HistoryEntry(time: DateTime.now().toUtc(), track: tr1));
  ctrl.currentTrack = tr1;
  ctrl.position = const Duration(minutes: 7);
  ctrl.duration = const Duration(minutes: 20);
  ctrl.playing = true;
  return ctrl;
}

Future<void> _maybeSaveShot(WidgetTester tester, String name) async {
  final outDir = Platform.environment['QARI_SHOTS_DIR'];
  if (outDir == null || outDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot_root')),
    );
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    if (bytes != null) {
      await Directory(outDir).create(recursive: true);
      await File('$outDir/$name.png')
          .writeAsBytes(bytes.buffer.asUint8List());
    }
  });
}

void main() {
  testWidgets(
    'renders all tabs, mini player, full player, and settings without overflow',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync('qari_ui_test');
      addTearDown(() => dir.deleteSync(recursive: true));

      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = _makeSeededController(dir);
      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('shot_root'),
          child: QariMobileApp(ctrl: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // Home tab renders Hero continue card + Favorites + MiniPlayerBar
      expect(find.text('Qari'), findsOneWidget);
      expect(find.text('Continue listening'), findsOneWidget);
      expect(find.text('Quick play'), findsOneWidget);
      expect(find.byType(MiniPlayerBar), findsOneWidget);
      await _maybeSaveShot(tester, '01_home');

      // Switch through all tabs
      await tester.tap(find.text('Qaris'));
      await tester.pumpAndSettle();
      expect(find.text('Mishary Rashid Alafasy'), findsWidgets);
      await _maybeSaveShot(tester, '02_qaris');

      // Open Qari detail and verify Random Surah button at top
      await tester.tap(find.text('Mishary Rashid Alafasy').first);
      await tester.pumpAndSettle();
      expect(find.text('Random Surah'), findsOneWidget);
      await _maybeSaveShot(tester, '02b_qari_detail');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Surahs'));
      await tester.pumpAndSettle();
      expect(find.text('Al-Kahf'), findsWidgets);
      await _maybeSaveShot(tester, '03_surahs');

      // Open Surah Qaris and verify Random Qari button at top
      await tester.tap(find.text('Al-Kahf').first);
      await tester.pumpAndSettle();
      expect(find.text('Random Qari'), findsOneWidget);
      await _maybeSaveShot(tester, '03b_surah_qaris');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Radio'));
      await tester.pumpAndSettle();
      expect(find.text('Main Quran Radio — Cairo'), findsOneWidget);

      await tester.tap(find.text('Library'));
      await tester.pumpAndSettle();
      expect(find.text('No offline surahs yet'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsOneWidget);

      await tester.tap(find.text('Random'));
      await tester.pumpAndSettle();
      expect(find.text('Random Qari for a Surah'), findsOneWidget);
      expect(find.text('New custom recipe'), findsOneWidget);

      // Open FullPlayerSheet from MiniPlayerBar
      await tester.tap(find.byType(MiniPlayerBar));
      await tester.pumpAndSettle();
      expect(find.byType(FullPlayerSheet), findsOneWidget);
      await _maybeSaveShot(tester, '04_player');
      final playerScroll = find.descendant(
        of: find.byType(FullPlayerSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Up next'),
        200,
        scrollable: playerScroll,
      );
      expect(find.text('Up next'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hifz · Ayah repeat'),
        200,
        scrollable: playerScroll,
      );
      expect(find.text('Hifz · Ayah repeat'), findsOneWidget);

      // Close sheet and open Settings
      Navigator.of(tester.element(find.byType(FullPlayerSheet))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Preload & buffer'), 250);
      expect(find.text('Preload & buffer'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Madinah'), -250);

      // Live theme switch works
      await tester.tap(find.text('Madinah'));
      await tester.pumpAndSettle();
      expect(ctrl.store.settings.theme, 'madinah');
      expect(paletteById(ctrl.store.settings.theme).id, 'madinah');
      await _maybeSaveShot(tester, '05_settings');
    },
  );
}
