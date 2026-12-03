import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:material_ui/material_ui.dart';

import 'core/player.dart';
import 'ui/screens/home_tab.dart';
import 'ui/screens/library_tab.dart';
import 'ui/screens/qaris_tab.dart';
import 'ui/screens/radio_tab.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/screens/surahs_tab.dart';
import 'ui/themes.dart';
import 'ui/widgets/design_system.dart';
import 'ui/widgets/player_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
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

  void _selectTab(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final p = widget.palette;

    if (ctrl.statusBanner != null) {
      final msg = ctrl.statusBanner!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ctrl.clearFlash();
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(msg),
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
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.accentSoft,
                border: Border.all(color: p.accent.withValues(alpha: 0.35)),
              ),
              child: Icon(Icons.auto_stories_rounded, color: p.accent, size: 32),
            ),
            const SizedBox(height: 18),
            Text(
              'Qari',
              style: TextStyle(
                color: p.text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: p.accent),
            ),
            const SizedBox(height: 10),
            Text(
              'Loading reciters and surahs...',
              style: TextStyle(color: p.subtext, fontSize: 13),
            ),
          ],
        ),
      );
    } else if (ctrl.error != null && ctrl.catalog == null) {
      body = QariEmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not reach catalog',
        message: ctrl.error!,
        palette: p,
        actionLabel: 'Try again',
        onAction: ctrl.reloadCatalog,
      );
    } else {
      body = IndexedStack(
        index: _tab,
        children: [
          HomeTab(
            ctrl: ctrl,
            palette: p,
            onSelectTab: _selectTab,
            onOpenSettings: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => SettingsScreen(ctrl: ctrl),
              ),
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
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(
            top: BorderSide(color: p.borderSubtle, width: 0.7),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Qaris',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Surahs',
            ),
            NavigationDestination(
              icon: Icon(Icons.radio_outlined),
              selectedIcon: Icon(Icons.radio_rounded),
              label: 'Radio',
            ),
            NavigationDestination(
              icon: Icon(Icons.library_music_outlined),
              selectedIcon: Icon(Icons.library_music_rounded),
              label: 'Library',
            ),
          ],
        ),
      ),
    );
  }
}
