import 'package:material_ui/material_ui.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'core/player.dart';
import 'ui/screens/home_tab.dart';
import 'ui/screens/library_tab.dart';
import 'ui/screens/qaris_tab.dart';
import 'ui/screens/radio_tab.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/surahs_tab.dart';
import 'ui/themes.dart';
import 'ui/widgets/player_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'dev.qari.mobile.audio',
    androidNotificationChannelName: 'Qari Playback',
    androidNotificationOngoing: true,
  );
  final ctrl = QariAppController();
  runApp(QariMobileApp(ctrl: ctrl));
  ctrl.init();
}

class QariMobileApp extends StatelessWidget {
  final QariAppController ctrl;

  const QariMobileApp({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final palette = paletteById(ctrl.store.settings.theme);
        return MaterialApp(
          title: 'Qari',
          debugShowCheckedModeBanner: false,
          theme: palette.toThemeData(),
          home: _MainShell(ctrl: ctrl, palette: palette),
        );
      },
    );
  }
}

class _MainShell extends StatefulWidget {
  final QariAppController ctrl;
  final QariPalette palette;

  const _MainShell({required this.ctrl, required this.palette});

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;

    if (ctrl.statusBanner != null) {
      final msg = ctrl.statusBanner!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ctrl.clearFlash();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(msg),
              backgroundColor: p.surfaceAlt,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      });
    }

    Widget body;
    if (ctrl.loading && ctrl.catalog == null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: p.accent),
            const SizedBox(height: 14),
            Text('Loading Qari catalog...', style: TextStyle(color: p.subtext)),
          ],
        ),
      );
    } else if (ctrl.error != null && ctrl.catalog == null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, color: p.live, size: 44),
              const SizedBox(height: 12),
              Text(ctrl.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.subtext)),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
                onPressed: ctrl.reloadCatalog,
              ),
            ],
          ),
        ),
      );
    } else {
      body = IndexedStack(
        index: _tab,
        children: [
          HomeTab(
            ctrl: ctrl,
            palette: p,
            onOpenSettings: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(ctrl: ctrl)),
            ),
          ),
          QarisTab(ctrl: ctrl, palette: p),
          SurahsTab(ctrl: ctrl, palette: p),
          RadioTab(ctrl: ctrl, palette: p),
          LibraryTab(ctrl: ctrl, palette: p),
        ],
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          body,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MiniPlayerBar(ctrl: ctrl, palette: p),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Qaris'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Surahs'),
          NavigationDestination(
              icon: Icon(Icons.radio_outlined),
              selectedIcon: Icon(Icons.radio_rounded),
              label: 'Radio'),
          NavigationDestination(
              icon: Icon(Icons.library_music_outlined),
              selectedIcon: Icon(Icons.library_music_rounded),
              label: 'Library'),
        ],
      ),
    );
  }
}
