import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../../core/utils/farsi_digits.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../report_strings.dart';

class ReportExpensePieChart extends StatelessWidget {
  const ReportExpensePieChart({
    required this.expenses,
    required this.currencyCode,
    required this.languageCode,
    super.key,
  });

  final List<ReportCategoryExpense> expenses;
  final String currencyCode;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    if (expenses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(strings.reportNoExpenses),
        ),
      );
    }
    final theme = Theme.of(context);
    final total = expenses.fold<double>(
      0,
      (sum, item) => sum + item.amountMinor.toDouble(),
    );
    final colors = [
      theme.colorScheme.primary,
      theme.colorScheme.error,
      theme.colorScheme.tertiary,
      theme.colorScheme.secondary,
      theme.colorScheme.primaryContainer,
      theme.colorScheme.errorContainer,
      theme.colorScheme.tertiaryContainer,
    ];
    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 40,
              sectionsSpace: 2,
              sections: [
                for (var index = 0; index < expenses.length; index++)
                  () {
                    final value = expenses[index].amountMinor.toDouble();
                    final percentage = total > 0 ? (value / total * 100) : 0.0;
                    final showLabel = percentage >= 5;
                    return PieChartSectionData(
                      value: value,
                      color: colors[index % colors.length],
                      radius: 58,
                      title: showLabel
                          ? '${localizeNumber(percentage.round(), languageCode)}%'
                          : '',
                      titleStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < expenses.length; index++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              radius: 6,
              backgroundColor: colors[index % colors.length],
            ),
            title: Text(
              expenses[index].nameFor(languageCode),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              MoneyFormatter.format(
                amountMinor: expenses[index].amountMinor,
                currencyCode: currencyCode,
                languageCode: languageCode,
              ),
            ),
            trailing: Text(
              '${localizeNumber((expenses[index].amountMinor / total * 100).round(), languageCode)}${languageCode == 'fa' ? '٪' : '%'}',
              style: theme.textTheme.labelLarge,
            ),
          ),
      ],
    );
  }
}
