import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/theme/feature_badge_style.dart';
import '../../reports/presentation/report_strings.dart';
import 'widgets/more_menu_section.dart';
import 'widgets/more_menu_tile.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final accounts = FeatureBadgeStyle.accounts(context);
    final categories = FeatureBadgeStyle.categories(context);
    final reports = FeatureBadgeStyle.reports(context);
    final budgets = FeatureBadgeStyle.budgets(context);
    final portfolio = FeatureBadgeStyle.portfolio(context);
    final netWorth = FeatureBadgeStyle.netWorth(context);
    final expense = FeatureBadgeStyle.expense(context);
    final income = FeatureBadgeStyle.income(context);
    final settings = FeatureBadgeStyle.settings(context);
    final backup = FeatureBadgeStyle.backup(context);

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
                backgroundColor: accounts.backgroundColor,
                iconColor: accounts.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.category_2_outline,
                title: strings.categories,
                subtitle: strings.categoriesDescription,
                onTap: () => context.push('/categories'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: categories.backgroundColor,
                iconColor: categories.iconColor,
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
                backgroundColor: reports.backgroundColor,
                iconColor: reports.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.note_outline,
                title: strings.budgets,
                subtitle: strings.budgetsDescription,
                onTap: () => context.push('/budgets'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: budgets.backgroundColor,
                iconColor: budgets.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.trend_up_outline,
                title: strings.portfolio,
                subtitle: strings.portfolioDescription,
                onTap: () => context.push('/portfolio'),
                availabilityLabel: strings.portfolio,
                backgroundColor: portfolio.backgroundColor,
                iconColor: portfolio.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.bank_outline,
                title: strings.netWorth,
                subtitle: strings.netWorthDescription,
                onTap: () => context.push('/net-worth'),
                availabilityLabel: strings.netWorth,
                backgroundColor: netWorth.backgroundColor,
                iconColor: netWorth.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.money_send_outline,
                title: strings.expense,
                subtitle: strings.expensesDescription,
                onTap: () => context.push('/expenses'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: expense.backgroundColor,
                iconColor: expense.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.money_recive_outline,
                title: strings.income,
                subtitle: strings.incomeDescription,
                onTap: () => context.push('/income'),
                availabilityLabel: strings.comingSoon,
                backgroundColor: income.backgroundColor,
                iconColor: income.iconColor,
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
                backgroundColor: settings.backgroundColor,
                iconColor: settings.iconColor,
              ),
              MoreMenuTile(
                icon: EneftyIcons.document_download_outline,
                title: strings.backup,
                subtitle: strings.backupDescription,
                onTap: () => context.push('/backup'),
                availabilityLabel: strings.backup,
                backgroundColor: backup.backgroundColor,
                iconColor: backup.iconColor,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
