import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../accounts/domain/account.dart';

class TransactionAccountField extends StatelessWidget {
  const TransactionAccountField({
    required this.accounts,
    required this.selectedAccountId,
    required this.onChanged,
    super.key,
  });

  final List<Account> accounts;
  final String? selectedAccountId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final selectedId =
        accounts.any((account) => account.id == selectedAccountId)
        ? selectedAccountId
        : accounts.first.id;
    return DropdownButtonFormField<String>(
      initialValue: selectedId,
      decoration: InputDecoration(labelText: strings.selectAccount),
      items: [
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text('${account.name} (${account.currencyCode})'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
