import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../localizations/app_strings.dart';

class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final labels = [
      strings.dashboard,
      strings.activity,
      strings.accounts,
      strings.more,
    ];
    const icons = [
      (EneftyIcons.home_outline, EneftyIcons.home_bold),
      (EneftyIcons.activity_outline, EneftyIcons.activity_bold),
      (EneftyIcons.wallet_2_outline, EneftyIcons.wallet_2_bold),
      (EneftyIcons.grid_2_outline, EneftyIcons.grid_2_bold),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: [
          for (var index = 0; index < labels.length; index++)
            NavigationDestination(
              icon: Icon(icons[index].$1),
              selectedIcon: Icon(icons[index].$2),
              label: labels[index],
            ),
        ],
      ),
    );
  }
}
