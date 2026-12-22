import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/widgets/demo_switcher_bar.dart';
import '../../providers/app_state_provider.dart';
import 'assignments_screen.dart';
import 'supplies_sync_screen.dart';
import 'tactical_map_screen.dart';

/// 3-tab dark tactical Rescuer shell: Assignments | Tactical Map | Supplies & Sync.
class RescuerShell extends StatefulWidget {
  const RescuerShell({super.key});

  @override
  State<RescuerShell> createState() => _RescuerShellState();
}

class _RescuerShellState extends State<RescuerShell> {
  int _currentIndex = 0;

  static const List<Widget> _pages = <Widget>[
    AssignmentsScreen(),
    TacticalMapScreen(),
    SuppliesSyncScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final AppStateProvider appState = context.watch<AppStateProvider>();

    final String title = switch (_currentIndex) {
      0 => 'Assignments',
      1 => 'Tactical Map',
      _ => 'Supplies & Sync',
    };

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            const Icon(
              Icons.shield_rounded,
              size: 20,
              color: EchoTheme.tacticalCyan,
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
          ],
        ),
        actions: const <Widget>[
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: DemoSwitcherPill()),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (int idx) => setState(() => _currentIndex = idx),
        animationDuration: appState.shouldDisableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Assignments',
          ),
          NavigationDestination(
            icon: Icon(Icons.radar_outlined),
            selectedIcon: Icon(Icons.radar_rounded),
            label: 'Tactical Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.sync_outlined),
            selectedIcon: Icon(Icons.sync_rounded),
            label: 'Supplies & Sync',
          ),
        ],
      ),
    );
  }
}

