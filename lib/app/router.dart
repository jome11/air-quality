import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/providers.dart';
import '../features/overview/presentation/views/overview_view.dart';
import '../features/compare/presentation/views/compare_view.dart';
import '../features/history/presentation/views/history_view.dart';
import '../features/alerts/presentation/views/alerts_view.dart';
import '../features/locations/presentation/views/locations_view.dart';
import '../features/analysis/presentation/views/analysis_view.dart';
import '../features/about/presentation/views/about_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return AppScaffold(child: child, currentPath: state.uri.path);
        },
        routes: [
          GoRoute(path: '/', builder: (context, state) => const OverviewView()),
          GoRoute(path: '/compare', builder: (context, state) => const CompareView()),
          GoRoute(path: '/history', builder: (context, state) => const HistoryView()),
          GoRoute(path: '/alerts', builder: (context, state) => const AlertsView()),
          GoRoute(path: '/locations', builder: (context, state) => const LocationsView()),
          GoRoute(path: '/analysis', builder: (context, state) => const AnalysisView()),
          GoRoute(path: '/about', builder: (context, state) => const AboutView()),
        ],
      ),
    ],
  );
});

class AppScaffold extends ConsumerWidget {
  final Widget child;
  final String currentPath;

  const AppScaffold({super.key, required this.child, required this.currentPath});

  int _currentIndex(String path) {
    if (path.startsWith('/compare')) return 1;
    if (path.startsWith('/history')) return 2;
    if (path.startsWith('/alerts')) return 3;
    if (path.startsWith('/locations')) return 4;
    if (path.startsWith('/analysis')) return 5;
    if (path.startsWith('/about')) return 6;
    return 0;
  }

  void _onItemTapped(BuildContext context, int index) {
    switch (index) {
      case 0: context.go('/'); break;
      case 1: context.go('/compare'); break;
      case 2: context.go('/history'); break;
      case 3: context.go('/alerts'); break;
      case 4: context.go('/locations'); break;
      case 5: context.go('/analysis'); break;
      case 6: context.go('/about'); break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final useMock = ref.watch(useMockProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isWide = MediaQuery.of(context).size.width >= 768;
    final currentIndex = _currentIndex(currentPath);

    return Scaffold(
      body: Column(
        children: [
          // Thin, flat MOCK DATA bar if USE_MOCK=true
          if (useMock)
            Container(
              width: double.infinity,
              color: Colors.grey.shade300,
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
              child: const Text(
                'Mock data mode active (--dart-define=USE_MOCK=true)',
                style: TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),
          Expanded(
            child: Row(
              children: [
                if (isWide)
                  NavigationRail(
                    selectedIndex: currentIndex,
                    onDestinationSelected: (index) => _onItemTapped(context, index),
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Overview')),
                      NavigationRailDestination(icon: Icon(Icons.compare_arrows_outlined), selectedIcon: Icon(Icons.compare_arrows), label: Text('Compare')),
                      NavigationRailDestination(icon: Icon(Icons.show_chart_outlined), selectedIcon: Icon(Icons.show_chart), label: Text('History')),
                      NavigationRailDestination(icon: Icon(Icons.notifications_outlined), selectedIcon: Icon(Icons.notifications), label: Text('Alerts')),
                      NavigationRailDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: Text('Locations')),
                      NavigationRailDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: Text('Analysis')),
                      NavigationRailDestination(icon: Icon(Icons.info_outline), selectedIcon: Icon(Icons.info), label: Text('About')),
                    ],
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24.0),
                          child: IconButton(
                            icon: Icon(themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
                            onPressed: () => ref.read(themeModeProvider.notifier).toggleTheme(),
                            tooltip: 'Toggle Theme',
                            style: IconButton.styleFrom(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (isWide) const VerticalDivider(thickness: 1, width: 1),
                Expanded(
                  child: Scaffold(
                    appBar: AppBar(
                      title: const Text('Air quality: Merkato and AASTU', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      actions: [
                        if (!isWide)
                          IconButton(
                            icon: Icon(themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
                            onPressed: () => ref.read(themeModeProvider.notifier).toggleTheme(),
                            tooltip: 'Toggle Theme',
                          ),
                      ],
                    ),
                    body: child,
                    bottomNavigationBar: !isWide
                        ? NavigationBar(
                            selectedIndex: currentIndex,
                            onDestinationSelected: (index) => _onItemTapped(context, index),
                            destinations: const [
                              NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Overview'),
                              NavigationDestination(icon: Icon(Icons.compare_arrows_outlined), label: 'Compare'),
                              NavigationDestination(icon: Icon(Icons.show_chart_outlined), label: 'History'),
                              NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Alerts'),
                              NavigationDestination(icon: Icon(Icons.place_outlined), label: 'Locations'),
                              NavigationDestination(icon: Icon(Icons.description_outlined), label: 'Analysis'),
                              NavigationDestination(icon: Icon(Icons.info_outline), label: 'About'),
                            ],
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
