import 'package:flutter/material.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../accounts/domain/account.dart';
import 'dashboard_empty_state.dart';
import 'dashboard_hero_card.dart';

class DashboardAccountsSection extends StatelessWidget {
  const DashboardAccountsSection({required this.accounts, super.key});

  final List<Account> accounts;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    if (accounts.isEmpty) {
      return DashboardEmptyState(
        title: strings.noAccounts,
        description: strings.createFirstAccount,
        icon: EneftyIcons.wallet_2_outline,
      );
    }

    return DashboardHeroCard(accounts: accounts);
  }
}
