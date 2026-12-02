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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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

    final activeColor = isDark
        ? theme.colorScheme.primary
        : const Color(0xFF0A2540);

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF152238).withValues(alpha: 0.95)
                  : Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(36),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  backgroundColor: Colors.transparent,
                  indicatorColor: activeColor,
                  iconTheme: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return IconThemeData(
                        color: isDark ? Colors.black : Colors.white,
                        size: 22,
                      );
                    }
                    return IconThemeData(
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      size: 22,
                    );
                  }),
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: activeColor,
                      );
                    }
                    return TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                    );
                  }),
                ),
                child: NavigationBar(
                  elevation: 0,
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
              ),
            ),
          ),
        ),
      ),
    );
  }
}
