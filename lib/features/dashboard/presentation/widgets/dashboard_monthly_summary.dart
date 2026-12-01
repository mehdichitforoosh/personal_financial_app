import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../providers/dashboard_providers.dart';
import 'dashboard_error_state.dart';

class DashboardMonthlySummary extends ConsumerWidget {
  const DashboardMonthlySummary({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final summary = ref.watch(monthlyCashFlowProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.monthlyCashFlow,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(strings.monthToDate, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        summary.when(
          loading: () => const Card(
            child: SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (error, stackTrace) => DashboardErrorState(
            title: strings.couldNotLoadMonthlySummary,
            retryLabel: strings.retry,
            message: error.toString(),
            onRetry: () => ref.invalidate(monthlyCashFlowProvider),
          ),
          data: (items) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (items.isEmpty)
                    Text(strings.noMonthlyTransactions)
                  else
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CurrencyCashFlowRow(
                          currencyCode: item.currencyCode,
                          incomeMinor: item.incomeMinor,
                          expenseMinor: item.expenseMinor,
                        ),
                      ),
                  Text(
                    strings.monthlyCurrencyDisclosure,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CurrencyCashFlowRow extends StatelessWidget {
  const _CurrencyCashFlowRow({
    required this.currencyCode,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String currencyCode;
  final int incomeMinor;
  final int expenseMinor;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${strings.currencyName(currencyCode)} ($currencyCode)',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _CashFlowAmount(
                label: strings.income,
                amount: incomeMinor,
                currencyCode: currencyCode,
                languageCode: language,
                icon: EneftyIcons.arrow_down_2_outline,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CashFlowAmount(
                label: strings.expense,
                amount: expenseMinor,
                currencyCode: currencyCode,
                languageCode: language,
                icon: EneftyIcons.arrow_up_2_outline,
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CashFlowAmount extends StatelessWidget {
  const _CashFlowAmount({
    required this.label,
    required this.amount,
    required this.currencyCode,
    required this.languageCode,
    required this.icon,
    required this.color,
  });

  final String label;
  final int amount;
  final String currencyCode;
  final String languageCode;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                MoneyFormatter.format(
                  amountMinor: amount,
                  currencyCode: currencyCode,
                  languageCode: languageCode,
                ),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
