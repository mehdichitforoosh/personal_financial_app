import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../transactions/domain/transaction_kind.dart';

class DashboardQuickAddButton extends StatelessWidget {
  const DashboardQuickAddButton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 76),
      child: FloatingActionButton.extended(
        onPressed: () => _showActions(context),
        icon: const Icon(EneftyIcons.add_outline),
        label: Text(strings.addTransaction),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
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
