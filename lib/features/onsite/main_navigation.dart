import 'package:flutter/material.dart';

import '../../core/services/maps_api.dart';
import '../../core/theme/app_theme.dart';
import 'package:main_app_spm/features/back-office/profile_page.dart';
import 'repairs_page.dart';

/// Root scaffold that hosts the Map, Repairs, and Profile tabs.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  // IndexedStack keeps every page's state (e.g. map camera position,
  // scroll offsets) alive when switching tabs instead of rebuilding it.
  final List<Widget> _pages = const [
    MapsApiPage(),
    RepairsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: context.appSecondaryBackground,
          border: Border(
            top: BorderSide(color: context.appSecondaryBorder, width: 1.2),
          ),
        ),
        child: NavigationBar(
          height: 72,
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon: Icon(Icons.map),
              label: 'Map',
            ),
            NavigationDestination(
              icon: Icon(Icons.build_outlined),
              selectedIcon: Icon(Icons.build),
              label: 'Repairs',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
