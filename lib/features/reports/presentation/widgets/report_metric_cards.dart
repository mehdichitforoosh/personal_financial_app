import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../report_strings.dart';

class ReportMetricCards extends StatelessWidget {
  const ReportMetricCards({
    required this.totals,
    required this.languageCode,
    super.key,
  });

  final ReportCurrencyTotals totals;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: strings.income,
            value: BigInt.from(totals.incomeMinor),
            currencyCode: totals.currencyCode,
            languageCode: languageCode,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricCard(
            label: strings.expense,
            value: BigInt.from(totals.expenseMinor),
            currencyCode: totals.currencyCode,
            languageCode: languageCode,
            color: theme.colorScheme.error,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MetricCard(
            label: strings.reportNetCashFlow,
            value: totals.netMinor,
            currencyCode: totals.currencyCode,
            languageCode: languageCode,
            color: totals.netMinor < BigInt.zero
                ? theme.colorScheme.error
                : theme.colorScheme.tertiary,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.currencyCode,
    required this.languageCode,
    required this.color,
  });

  final String label;
  final BigInt value;
  final String currencyCode;
  final String languageCode;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  MoneyFormatter.formatBigInt(
                    amountMinor: value,
                    currencyCode: currencyCode,
                    languageCode: languageCode,
                  ),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
