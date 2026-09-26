import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/theme_mode_notifier.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/auth_notifier.dart';
import '../../leaderboard/presentation/leaderboard_tab.dart';
import '../../play/presentation/play_tab.dart';
import '../../profile/presentation/profile_tab.dart';
import 'home_tab.dart';


class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _currentIndex = 0;

  static const _titles = ['Home', 'Play', 'Rank', 'Profile'];
  static const _backdrops = [MusicBackdrop.home, MusicBackdrop.play, MusicBackdrop.ranks, MusicBackdrop.profile];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(Theme.of(context).brightness),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  RotationTransition(turns: animation, child: ScaleTransition(scale: animation, child: child)),
              child: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                key: ValueKey(isDark),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () => ref.read(authNotifierProvider.notifier).logout(),
          ),
        ],
      ),
      body: MusicBackground(
        variant: _backdrops[_currentIndex],
        child: IndexedStack(
          index: _currentIndex,
          children: const [
            HomeTab(),
            PlayTab(),
            LeaderboardTab(),
            ProfileTab(),
          ],
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
