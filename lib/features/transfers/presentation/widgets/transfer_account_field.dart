import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../accounts/domain/account.dart';

class TransferAccountField extends StatelessWidget {
  const TransferAccountField({
    required this.accounts,
    required this.selectedAccountId,
    required this.label,
    required this.onChanged,
    super.key,
  });

  final List<Account> accounts;
  final String selectedAccountId;
  final String label;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$selectedAccountId'),
      initialValue: selectedAccountId,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              '${account.name} (${strings.currencyName(account.currencyCode)})',
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
