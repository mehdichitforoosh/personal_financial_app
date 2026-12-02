import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../transactions/domain/transaction_kind.dart';

class DashboardQuickActionBar extends StatelessWidget {
  const DashboardQuickActionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pillBg = isDark ? const Color(0xFF152238) : Colors.white;
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.06);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          // Deposit / Income Pill Button
          Expanded(
            flex: 4,
            child: _ActionPillButton(
              icon: EneftyIcons.import_outline,
              label: strings.income,
              backgroundColor: pillBg,
              borderColor: pillBorder,
              onTap: () => context.push(
                '/transactions/new?type=${TransactionKind.income.name}',
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Transfer Center Button
          _ActionPillButton(
            icon: EneftyIcons.arrow_swap_horizontal_outline,
            label: null,
            backgroundColor: pillBg,
            borderColor: pillBorder,
            onTap: () => context.push('/transfers/new'),
          ),
          const SizedBox(width: 10),

          // Withdraw / Expense Pill Button
          Expanded(
            flex: 4,
            child: _ActionPillButton(
              icon: EneftyIcons.export_outline,
              label: strings.expense,
              backgroundColor: pillBg,
              borderColor: pillBorder,
              onTap: () => context.push(
                '/transactions/new?type=${TransactionKind.expense.name}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String? label;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
              if (label != null) ...[
                const SizedBox(width: 8),
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
