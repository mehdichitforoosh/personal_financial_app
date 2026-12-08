import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/dates/app_calendar.dart';
import '../../../../core/dates/calendar_system.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/theme/feature_badge_style.dart';
import '../../../settings/providers/settings_providers.dart';
import '../../domain/account_history_entry.dart';

class AccountHistoryTile extends ConsumerWidget {
  const AccountHistoryTile({required this.entry, super.key});

  final AccountHistoryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final isIncome = entry.kind == AccountHistoryKind.income;
    final isPositive =
        isIncome || entry.kind == AccountHistoryKind.transferReceived;
    final isTransfer =
        entry.kind == AccountHistoryKind.transferSent ||
        entry.kind == AccountHistoryKind.transferReceived;
    final label = switch (entry.kind) {
      AccountHistoryKind.income =>
        '${strings.income} - ${entry.categoryNameFor(languageCode)}',
      AccountHistoryKind.expense =>
        '${strings.expense} - ${entry.categoryNameFor(languageCode)}',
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
    final formattedSign = isPositive ? '+' : '−';
    final formattedAmount = languageCode == 'fa'
        ? '\u200E$formattedSign$amount'
        : '$formattedSign$amount';

    final expense = FeatureBadgeStyle.expense(context);
    final income = FeatureBadgeStyle.income(context);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: isPositive
            ? income.backgroundColor
            : expense.backgroundColor,
        child: Icon(
          isTransfer
              ? EneftyIcons.arrow_swap_horizontal_outline
              : isIncome
              ? EneftyIcons.money_recive_outline
              : EneftyIcons.money_send_outline,
          color: isPositive
              ? income.iconColor
              : expense.iconColor,
        ),
      ),
      title: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          formatAppDate(
            entry.occurredAt,
            languageCode: languageCode,
            calendarSystem: calendarSystem,
          ),
          if (entry.note?.isNotEmpty ?? false) entry.note!,
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        formattedAmount,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: isPositive
              ? income.iconColor
              : expense.iconColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
