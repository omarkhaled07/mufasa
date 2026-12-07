import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../services/app_nav.dart';
import '../../state/app_state.dart';
import '../food/food_screen.dart';
import '../gym/gym_screen.dart';
import '../progress/progress_screen.dart';
import '../settings/settings_screen.dart';
import 'dashboard_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = <Widget>[
    DashboardScreen(),
    FoodScreen(),
    GymScreen(),
    ProgressScreen(),
  ];

  @override
  void initState() {
    super.initState();
    AppNav.tab.addListener(_onNavTab);
    AppNav.startWorkout.addListener(_onNavWorkout);
    // Starts the weekly adaptive-calorie check as soon as the app opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdaptiveState>();
    });
  }

  @override
  void dispose() {
    AppNav.tab.removeListener(_onNavTab);
    AppNav.startWorkout.removeListener(_onNavWorkout);
    super.dispose();
  }

  void _onNavTab() {
    if (!mounted) return;
    setState(() => _index = AppNav.tab.value.clamp(0, _pages.length - 1));
  }

  Future<void> _onNavWorkout() async {
    if (!mounted) return;
    setState(() => _index = 2);
    final gym = context.read<GymState>();
    if (gym.hasActiveWorkout) {
      openActiveWorkout(context);
      return;
    }
    await gym.startWorkout(name: S.activeWorkout);
    if (mounted) openActiveWorkout(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasActive = context.watch<GymState>().hasActiveWorkout;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.asset('assets/logo.png', width: 26, height: 26),
            ),
            const SizedBox(width: 10),
            Text(S.appName),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: S.navHome),
          NavigationDestination(
              icon: Icon(Icons.restaurant_outlined), label: S.navFood),
          NavigationDestination(
            icon: Badge(
                isLabelVisible: hasActive,
                child: const Icon(Icons.fitness_center)),
            label: S.navGym,
          ),
          NavigationDestination(
              icon: Icon(Icons.show_chart), label: S.navProgress),
        ],
      ),
    );
  }
}
