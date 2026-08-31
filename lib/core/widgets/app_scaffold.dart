import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared scaffold used by the four top-level destinations (Projects, My
/// Tasks, Reports, Settings) so the bottom navigation bar stays consistent
/// across the app shell.
class AppScaffold extends StatelessWidget {
  const AppScaffold({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const List<_Destination> _destinations = <_Destination>[
    _Destination('Projects', Icons.folder_outlined, Icons.folder),
    _Destination('My Tasks', Icons.checklist_outlined, Icons.checklist),
    _Destination('Reports', Icons.insights_outlined, Icons.insights),
    _Destination('Settings', Icons.settings_outlined, Icons.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(bottom: false, child: navigationShell),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (int index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: <Widget>[
          for (final _Destination d in _destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
            ),
        ],
      ),
    );
  }
}

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
