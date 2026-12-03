import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/transactions/domain/transaction_kind.dart';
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
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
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

              // Option 3: Central Quick Add (+) Button in Floating Navigation Bar
              Positioned(
                top: -10,
                child: GestureDetector(
                  onTap: () => _showQuickAddActions(context),
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          activeColor,
                          activeColor.withValues(alpha: 0.88),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: activeColor.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      EneftyIcons.add_outline,
                      color: Colors.white,
                      size: 26,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showQuickAddActions(BuildContext context) async {
    final strings = AppStrings.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _QuickActionTile(
                  icon: EneftyIcons.money_send_outline,
                  label: strings.expense,
                  color: Theme.of(context).colorScheme.error,
                  onTap: () =>
                      Navigator.pop(context, TransactionKind.expense.name),
                ),
                _QuickActionTile(
                  icon: EneftyIcons.money_recive_outline,
                  label: strings.income,
                  color: Theme.of(context).colorScheme.primary,
                  onTap: () =>
                      Navigator.pop(context, TransactionKind.income.name),
                ),
                _QuickActionTile(
                  icon: EneftyIcons.arrow_swap_horizontal_outline,
                  label: strings.transfer,
                  color: Theme.of(context).colorScheme.tertiary,
                  onTap: () => Navigator.pop(context, 'transfer'),
                ),
                _QuickActionTile(
                  icon: EneftyIcons.wallet_2_outline,
                  label: strings.addAccount,
                  color: Theme.of(context).colorScheme.secondary,
                  onTap: () => Navigator.pop(context, 'account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!context.mounted || action == null) return;
    if (action == 'account') {
      context.push('/accounts/new');
    } else if (action == 'transfer') {
      context.push('/transfers/new');
    } else {
      context.push('/transactions/new?type=$action');
    }
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, color: color),
      ),
      title: Text(label),
      trailing: const Icon(EneftyIcons.arrow_right_outline),
    );
  }
}
