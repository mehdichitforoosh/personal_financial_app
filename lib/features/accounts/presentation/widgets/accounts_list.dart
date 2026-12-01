import 'package:flutter/material.dart';

import '../../domain/account.dart';
import 'account_balance_card.dart';

class AccountsList extends StatelessWidget {
  const AccountsList({
    required this.accounts,
    required this.onEdit,
    required this.onArchive,
    super.key,
  });

  final List<Account> accounts;
  final ValueChanged<Account> onEdit;
  final ValueChanged<Account> onArchive;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final account in accounts)
          AccountBalanceCard(
            account: account,
            onEdit: () => onEdit(account),
            onArchive: () => onArchive(account),
          ),
      ],
    );
  }
}
