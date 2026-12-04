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
              ),
              MoreMenuTile(
                icon: EneftyIcons.category_2_outline,
                title: strings.categories,
                subtitle: strings.categoriesDescription,
                onTap: () => context.push('/categories'),
                availabilityLabel: strings.comingSoon,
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
              ),
              MoreMenuTile(
                icon: EneftyIcons.chart_2_outline,
                title: strings.budgets,
                subtitle: strings.budgetsDescription,
                onTap: () => context.push('/budgets'),
                availabilityLabel: strings.comingSoon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.trend_up_outline,
                title: strings.portfolio,
                subtitle: strings.portfolioDescription,
                onTap: () => context.push('/portfolio'),
                availabilityLabel: strings.portfolio,
              ),
              MoreMenuTile(
                icon: EneftyIcons.bank_outline,
                title: strings.netWorth,
                subtitle: strings.netWorthDescription,
                onTap: () => context.push('/net-worth'),
                availabilityLabel: strings.netWorth,
              ),
              MoreMenuTile(
                icon: EneftyIcons.arrow_down_outline,
                title: strings.expense,
                subtitle: strings.expensesDescription,
                onTap: () => context.push('/expenses'),
                availabilityLabel: strings.comingSoon,
              ),
              MoreMenuTile(
                icon: EneftyIcons.arrow_up_outline,
                title: strings.income,
                subtitle: strings.incomeDescription,
                onTap: () => context.push('/income'),
                availabilityLabel: strings.comingSoon,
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
              ),
              MoreMenuTile(
                icon: EneftyIcons.document_download_outline,
                title: strings.backup,
                subtitle: strings.backupDescription,
                onTap: () => context.push('/backup'),
                availabilityLabel: strings.backup,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
