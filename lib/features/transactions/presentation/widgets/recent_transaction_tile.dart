import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/dates/app_calendar.dart';
import '../../../../core/dates/calendar_system.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../settings/providers/settings_providers.dart';
import '../../domain/financial_transaction.dart';
import '../../domain/transaction_kind.dart';

class RecentTransactionTile extends ConsumerWidget {
  const RecentTransactionTile({
    required this.transaction,
    this.onCorrect,
    super.key,
  });

  final RecentTransaction transaction;
  final VoidCallback? onCorrect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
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
        '${transaction.accountName} · ${formatAppDate(transaction.occurredAt, languageCode: languageCode, calendarSystem: calendarSystem)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: onCorrect == null
          ? Text(
              '${isIncome ? '+' : '−'}$amount',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: isIncome
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${isIncome ? '+' : '−'}$amount',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: isIncome
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: onCorrect,
                  tooltip: strings.correctTransaction,
                  icon: const Icon(EneftyIcons.edit_2_outline),
                ),
              ],
            ),
    );
  }
}
