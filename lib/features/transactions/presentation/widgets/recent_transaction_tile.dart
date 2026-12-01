import 'package:flutter/material.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/extensions/jalali_extensions.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../domain/financial_transaction.dart';
import '../../domain/transaction_kind.dart';

class RecentTransactionTile extends StatelessWidget {
  const RecentTransactionTile({required this.transaction, super.key});

  final RecentTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final isIncome = transaction.kind == TransactionKind.income;
    final strings = AppStrings.of(context);
    final amount = MoneyFormatter.format(
      amountMinor: transaction.amountMinor,
      currencyCode: transaction.currencyCode,
      languageCode: languageCode,
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: isIncome
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.errorContainer,
        child: Icon(
          isIncome
              ? EneftyIcons.money_recive_outline
              : EneftyIcons.money_send_outline,
          color: isIncome
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
        ),
      ),
      title: Text(
        transaction.isSplit
            ? strings.splitExpense
            : transaction.categoryNameFor(languageCode),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${transaction.accountName} · ${_formatDate(transaction.occurredAt, languageCode)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${isIncome ? '+' : '−'}$amount',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: isIncome
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _formatDate(DateTime date, String languageCode) {
    final local = date.toLocal();
    if (languageCode == 'fa') {
      return local.toShamsiDate();
    }
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '${local.year}/$month/$day';
  }
}
