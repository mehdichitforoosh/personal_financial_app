import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../../core/dates/app_calendar.dart';
import '../../../../core/dates/calendar_system.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/theme/feature_badge_style.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final strings = AppStrings.of(context);
    final amount = MoneyFormatter.format(
      amountMinor: transaction.amountMinor,
      currencyCode: transaction.currencyCode,
      languageCode: languageCode,
    );

    final incomeColor = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final expenseColor = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final textColor = isIncome ? incomeColor : expenseColor;

    final formattedSign = isIncome ? '+' : '−';
    final formattedAmount = languageCode == 'fa'
        ? '\u200E$formattedSign$amount'
        : '$formattedSign$amount';

    final expense = FeatureBadgeStyle.expense(context);
    final income = FeatureBadgeStyle.income(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: isIncome
            ? income.backgroundColor
            : expense.backgroundColor,
        child: Icon(
              isIncome
              ? EneftyIcons.money_recive_outline
              : EneftyIcons.money_send_outline,
          color: isIncome
              ? income.iconColor
              : expense.iconColor,
        ),
      ),
      title: Text(
        transaction.isSplit
            ? strings.splitExpense
            : transaction.categoryNameFor(languageCode),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          '${transaction.accountName} · ${formatAppDate(transaction.occurredAt, languageCode: languageCode, calendarSystem: calendarSystem)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
      ),
      trailing: onCorrect == null
          ? Text(
              formattedAmount,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formattedAmount,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onCorrect,
                  tooltip: strings.correctTransaction,
                  icon: const Icon(EneftyIcons.edit_2_outline, size: 18),
                ),
              ],
            ),
    );
  }
}
