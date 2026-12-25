import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/discover_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/music_screen.dart';
import 'screens/shorts_screen.dart';
import 'services/api_service.dart';
import 'services/app_state.dart';
import 'services/download_manager.dart';
import 'theme.dart';
import 'widgets/mini_player.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: YoColors.bg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final downloads = DownloadManager();
  final state = AppState(downloads: downloads);
  await state.init();

  runApp(YoShortsApp(state: state));
}

class YoShortsApp extends StatelessWidget {
  final AppState state;

  const YoShortsApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YO shorts',
      debugShowCheckedModeBanner: false,
      theme: buildYoTheme(),
      home: HomeShell(state: state),
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final ApiService _api = ApiService();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.state, widget.state.downloads]),
      builder: (_, __) {
        final tab = widget.state.currentTab;
        return Scaffold(
          backgroundColor: YoColors.bg,
          body: Stack(
            children: [
              IndexedStack(
                index: tab,
                children: [
                  ShortsScreen(
                    state: widget.state,
                    api: _api,
                    isVisible: tab == 0,
                  ),
                  MusicScreen(state: widget.state, api: _api),
                  DiscoverScreen(state: widget.state, api: _api),
                  DownloadsScreen(state: widget.state),
                ],
              ),
              if (tab != 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: MiniPlayerBar(state: widget.state),
                ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0D0D14),
              border: Border(
                top: BorderSide(color: YoColors.border, width: 0.7),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavItem(
                      icon: Icons.bolt_rounded,
                      label: 'Shorts',
                      selected: tab == 0,
                      onTap: () => widget.state.setTab(0),
                    ),
                    _NavItem(
                      icon: Icons.music_note_rounded,
                      label: 'Music',
                      selected: tab == 1,
                      onTap: () => widget.state.setTab(1),
                    ),
                    _NavItem(
                      icon: Icons.explore_rounded,
                      label: 'Discover',
                      selected: tab == 2,
                      onTap: () => widget.state.setTab(2),
                    ),
                    _NavItem(
                      icon: Icons.download_done_rounded,
                      label: 'Downloads',
                      badgeCount: widget.state.downloads.downloadedVideos.length +
                          widget.state.downloads.downloadedSongs.length,
                      selected: tab == 3,
                      onTap: () => widget.state.setTab(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: selected ? YoColors.brandGradient : null,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: 22,
                    color: selected ? Colors.white : YoColors.textSecondary,
                  ),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -3,
                    right: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: YoColors.emerald,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        badgeCount > 9 ? '9+' : '$badgeCount',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? Colors.white : YoColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
