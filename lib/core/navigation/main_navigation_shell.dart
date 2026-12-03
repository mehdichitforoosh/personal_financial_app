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

    final activeColor = isDark
        ? theme.colorScheme.primary
        : const Color(0xFF0A2540);

    // Map branch index (0:Home, 1:Activity, 2:Accounts, 3:More)
    // to 5-slot navigation destinations (0:Home, 1:Activity, 2:CenterSlot, 3:Accounts, 4:More)
    final navIndex = switch (navigationShell.currentIndex) {
      0 => 0,
      1 => 1,
      2 => 3,
      3 => 4,
      _ => 0,
    };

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
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: NavigationBarTheme(
                      data: NavigationBarThemeData(
                        backgroundColor: Colors.transparent,
                        indicatorColor: activeColor,
                        indicatorShape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        iconTheme: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return IconThemeData(
                              color: isDark ? Colors.black : Colors.white,
                              size: 20,
                            );
                          }
                          return IconThemeData(
                            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                            size: 20,
                          );
                        }),
                        labelTextStyle: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: activeColor,
                            );
                          }
                          return TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                          );
                        }),
                      ),
                      child: NavigationBar(
                        elevation: 0,
                        height: 64,
                        selectedIndex: navIndex,
                        onDestinationSelected: (index) {
                          if (index == 2) {
                            _showQuickAddActions(context);
                            return;
                          }
                          final targetBranch = switch (index) {
                            0 => 0,
                            1 => 1,
                            3 => 2,
                            4 => 3,
                            _ => 0,
                          };
                          navigationShell.goBranch(
                            targetBranch,
                            initialLocation: targetBranch == navigationShell.currentIndex,
                          );
                        },
                        destinations: [
                          NavigationDestination(
                            icon: const Icon(EneftyIcons.home_outline),
                            selectedIcon: const Icon(EneftyIcons.home_bold),
                            label: strings.dashboard,
                          ),
                          NavigationDestination(
                            icon: const Icon(EneftyIcons.activity_outline),
                            selectedIcon: const Icon(EneftyIcons.activity_bold),
                            label: strings.activity,
                          ),
                          // Empty Center Slot reserved for Central FAB
                          const NavigationDestination(
                            icon: SizedBox.shrink(),
                            label: '',
                          ),
                          NavigationDestination(
                            icon: const Icon(EneftyIcons.wallet_2_outline),
                            selectedIcon: const Icon(EneftyIcons.wallet_2_bold),
                            label: strings.accounts,
                          ),
                          NavigationDestination(
                            icon: const Icon(EneftyIcons.grid_2_outline),
                            selectedIcon: const Icon(EneftyIcons.grid_2_bold),
                            label: strings.more,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Central Quick Add (+) FAB Button (Elevated & 56x56)
              Positioned(
                top: -14,
                child: GestureDetector(
                  onTap: () => _showQuickAddActions(context),
                  child: Container(
                    width: 56,
                    height: 56,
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
                          color: activeColor.withValues(alpha: 0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Icon(
                      EneftyIcons.add_outline,
                      color: Colors.white,
                      size: 28,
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
