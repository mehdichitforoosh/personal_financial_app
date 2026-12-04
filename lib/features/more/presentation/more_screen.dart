import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../reports/presentation/report_strings.dart';
import 'widgets/more_menu_section.dart';
import 'widgets/more_menu_tile.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final accountsBg = isDark ? Colors.blue.shade900.withValues(alpha: 0.4) : Colors.blue.shade50;
    final accountsIcon = isDark ? Colors.blue.shade300 : Colors.blue.shade700;

    final categoriesBg = isDark ? Colors.purple.shade900.withValues(alpha: 0.4) : Colors.purple.shade50;
    final categoriesIcon = isDark ? Colors.purple.shade300 : Colors.purple.shade700;

    final reportsBg = isDark ? Colors.teal.shade900.withValues(alpha: 0.4) : Colors.teal.shade50;
    final reportsIcon = isDark ? Colors.teal.shade300 : Colors.teal.shade700;

    final budgetsBg = isDark ? Colors.orange.shade900.withValues(alpha: 0.4) : Colors.orange.shade50;
    final budgetsIcon = isDark ? Colors.orange.shade300 : Colors.orange.shade700;

    final portfolioBg = isDark ? Colors.indigo.shade900.withValues(alpha: 0.4) : Colors.indigo.shade50;
    final portfolioIcon = isDark ? Colors.indigo.shade300 : Colors.indigo.shade700;

    final netWorthBg = isDark ? Colors.green.shade900.withValues(alpha: 0.4) : Colors.green.shade50;
    final netWorthIcon = isDark ? Colors.green.shade300 : Colors.green.shade700;

    final expenseColor = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final expenseBg = expenseColor.withValues(alpha: 0.12);

    final incomeColor = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final incomeBg = incomeColor.withValues(alpha: 0.12);

    final settingsBg = isDark ? Colors.blueGrey.shade900.withValues(alpha: 0.4) : Colors.blueGrey.shade50;
    final settingsIcon = isDark ? Colors.blueGrey.shade300 : Colors.blueGrey.shade700;

    final backupBg = isDark ? Colors.cyan.shade900.withValues(alpha: 0.4) : Colors.cyan.shade50;
    final backupIcon = isDark ? Colors.cyan.shade300 : Colors.cyan.shade700;

    return Scaffold(
      appBar: AppBar(title: Text(strings.more)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          MoreMenuSection(
            title: strings.management,
            children: [
              MoreMenuTile(
                icon: EneftyIcons.wallet_2_outline,
                title: strings.accounts,
                subtitle: strings.manageAccounts,
                onTap: () => context.go('/accounts'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: accountsBg,
                iconColor: accountsIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.category_2_outline,
                title: strings.categories,
                subtitle: strings.categoriesDescription,
                onTap: () => context.push('/categories'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: categoriesBg,
                iconColor: categoriesIcon,
              ),
            ],
          ),
          MoreMenuSection(
            title: strings.planningAndWealth,
            children: [
              MoreMenuTile(
                icon: EneftyIcons.chart_2_outline,
                title: strings.reports,
                subtitle: strings.reportsDescription,
                onTap: () => context.push('/reports'),
                availabilityLabel: strings.reports,
                backgroundColor: reportsBg,
                iconColor: reportsIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.receipt_item_outline,
                title: strings.budgets,
                subtitle: strings.budgetsDescription,
                onTap: () => context.push('/budgets'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: budgetsBg,
                iconColor: budgetsIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.trend_up_outline,
                title: strings.portfolio,
                subtitle: strings.portfolioDescription,
                onTap: () => context.push('/portfolio'),
                availabilityLabel: strings.portfolio,
                backgroundColor: portfolioBg,
                iconColor: portfolioIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.bank_outline,
                title: strings.netWorth,
                subtitle: strings.netWorthDescription,
                onTap: () => context.push('/net-worth'),
                availabilityLabel: strings.netWorth,
                backgroundColor: netWorthBg,
                iconColor: netWorthIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.money_send_outline,
                title: strings.expense,
                subtitle: strings.expensesDescription,
                onTap: () => context.push('/expenses'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: expenseBg,
                iconColor: expenseColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.money_recive_outline,
                title: strings.income,
                subtitle: strings.incomeDescription,
                onTap: () => context.push('/income'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: incomeBg,
                iconColor: incomeColor,
              ),
            ],
          ),
          MoreMenuSection(
            title: strings.appSection,
            children: [
              MoreMenuTile(
                icon: EneftyIcons.setting_2_outline,
                title: strings.settings,
                subtitle: strings.settingsDescription,
                onTap: () => context.push('/settings'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: settingsBg,
                iconColor: settingsIcon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.document_download_outline,
                title: strings.backup,
                subtitle: strings.backupDescription,
                onTap: () => context.push('/backup'),
                availabilityLabel: strings.backup,
                backgroundColor: backupBg,
                iconColor: backupIcon,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
