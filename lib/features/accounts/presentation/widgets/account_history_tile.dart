import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';

import '../../../../core/extensions/jalali_extensions.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../domain/account_history_entry.dart';

class AccountHistoryTile extends StatelessWidget {
  const AccountHistoryTile({required this.entry, super.key});

  final AccountHistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final isIncome = entry.kind == AccountHistoryKind.income;
    final isPositive =
        isIncome || entry.kind == AccountHistoryKind.transferReceived;
    final isTransfer =
        entry.kind == AccountHistoryKind.transferSent ||
        entry.kind == AccountHistoryKind.transferReceived;
    final label = switch (entry.kind) {
      AccountHistoryKind.income =>
        '${strings.income} · ${entry.categoryNameFor(languageCode)}',
      AccountHistoryKind.expense =>
        '${strings.expense} · ${entry.categoryNameFor(languageCode)}',
      AccountHistoryKind.transferSent => strings.transferSent(
        entry.otherAccountName ?? '',
      ),
      AccountHistoryKind.transferReceived => strings.transferReceived(
        entry.otherAccountName ?? '',
      ),
    };
    final amount = MoneyFormatter.format(
      amountMinor: entry.amountMinor,
      currencyCode: entry.currencyCode,
      languageCode: languageCode,
    );
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isPositive
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.errorContainer,
        child: Icon(
          isTransfer
              ? EneftyIcons.arrow_swap_horizontal_outline
              : isIncome
              ? EneftyIcons.money_recive_outline
              : EneftyIcons.money_send_outline,
        ),
      ),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          _formatDate(entry.occurredAt, languageCode),
          if (entry.note?.isNotEmpty ?? false) entry.note!,
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${isPositive ? '+' : '−'}$amount',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: isPositive
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.error,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  String _formatDate(DateTime date, String languageCode) {
    final local = date.toLocal();
    if (languageCode == 'fa') return local.toShamsiDate();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}/$month/$day';
  }
}
