import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../report_strings.dart';

class ReportSavingsGauge extends StatelessWidget {
  const ReportSavingsGauge({required this.totals, super.key});

  final ReportCurrencyTotals totals;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    if (totals.incomeMinor == 0) {
      return Center(child: Text(strings.reportNoIncomeForSavingsRate));
    }

    final net = totals.netMinor;
    final isDeficit = net < BigInt.zero;
    final rate = net.abs().toDouble() / totals.incomeMinor * 100;
    final displayedRate = rate.round();
    final gaugeValue = math.min(displayedRate, 100).toDouble();
    final theme = Theme.of(context);
    final color = isDeficit
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return Column(
      children: [
        SizedBox(
          width: 176,
          height: 176,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  startDegreeOffset: -90,
                  centerSpaceRadius: 58,
                  sectionsSpace: 0,
                  pieTouchData: PieTouchData(enabled: false),
                  sections: [
                    PieChartSectionData(
                      value: gaugeValue,
                      color: color,
                      radius: 16,
                      showTitle: false,
                    ),
                    PieChartSectionData(
                      value: 100 - gaugeValue,
                      color: theme.colorScheme.surfaceContainerHighest,
                      radius: 16,
                      showTitle: false,
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${isDeficit ? '−' : ''}${_localize(displayedRate, strings.isPersian)}%',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    strings.reportSavingsRate,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (isDeficit)
          Text(
            strings.reportSavingsRateDeficit,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }

  String _localize(int value, bool persian) {
    final digits = value.toString();
    if (!persian) return digits;
    const persianDigits = '۰۱۲۳۴۵۶۷۸۹';
    return digits.replaceAllMapped(
      RegExp(r'\d'),
      (match) => persianDigits[int.parse(match[0]!)],
    );
  }
}
