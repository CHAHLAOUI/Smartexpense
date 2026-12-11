import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final destinations = [
      (path: '/', icon: Icons.grid_view_rounded, label: s.home),
      (path: '/expenses', icon: Icons.receipt_long_rounded, label: s.expenses),
      (
        path: '/budgets',
        icon: Icons.pie_chart_outline_rounded,
        label: s.budgets,
      ),
      (
        path: '/assistant',
        icon: Icons.auto_awesome_rounded,
        label: s.assistant,
      ),
      (path: '/settings', icon: Icons.settings_outlined, label: s.settings),
    ];
    final selected = destinations.indexWhere((d) => d.path == location);
    return Scaffold(
      body: SafeArea(child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected < 0 ? 0 : selected,
        onDestinationSelected: (index) => context.go(destinations[index].path),
        destinations: [
          for (final d in destinations)
            NavigationDestination(icon: Icon(d.icon), label: d.label),
        ],
      ),
    );
  }
}
