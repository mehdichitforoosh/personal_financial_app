import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/localizations/app_strings.dart';

class TransactionEmptyAccounts extends StatelessWidget {
  const TransactionEmptyAccounts({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(EneftyIcons.wallet_2_outline, size: 44),
            const SizedBox(height: 12),
            Text(strings.chooseAccount, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push('/accounts/new'),
              icon: const Icon(EneftyIcons.add_outline),
              label: Text(strings.addAccount),
            ),
          ],
        ),
      ),
    );
  }
}
