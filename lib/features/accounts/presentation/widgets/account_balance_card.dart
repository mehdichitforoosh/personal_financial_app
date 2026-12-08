import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../domain/account.dart';

class AccountBalanceCard extends StatelessWidget {
  const AccountBalanceCard({
    required this.account,
    this.onEdit,
    this.onArchive,
    super.key,
  });

  final Account account;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      child: ListTile(
        onTap: () => context.push('/accounts/${account.id}'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(_iconFor(account.type)),
        ),
        title: Text(account.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(strings.accountTypeName(account.type)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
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
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: account.currentBalanceMinor < 0
                            ? const Color(0xFFEF4444)
                            : null,
                      ),
                ),
              ],
            ),
            if (onEdit != null && onArchive != null)
              PopupMenuButton<String>(
                tooltip: strings.accountActions,
                onSelected: (action) {
                  if (action == 'edit') onEdit!();
                  if (action == 'archive') onArchive!();
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(strings.editAccount),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(strings.archiveAccount),
                  ),
                ],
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
