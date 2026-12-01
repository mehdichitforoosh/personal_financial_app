import 'package:flutter/material.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../domain/account.dart';

class AccountBalanceCard extends StatelessWidget {
  const AccountBalanceCard({required this.account, super.key});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(_iconFor(account.type)),
        ),
        title: Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(strings.accountTypeName(account.type)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              strings.currentBalance,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            Text(
              MoneyFormatter.format(
                amountMinor: account.currentBalanceMinor,
                currencyCode: account.currencyCode,
                languageCode: locale,
              ),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(AccountType type) {
    return switch (type) {
      AccountType.bank => EneftyIcons.bank_outline,
      AccountType.cash => EneftyIcons.money_outline,
      AccountType.savings => EneftyIcons.safe_home_outline,
      AccountType.wallet => EneftyIcons.wallet_2_outline,
      AccountType.other => EneftyIcons.building_outline,
    };
  }
}
