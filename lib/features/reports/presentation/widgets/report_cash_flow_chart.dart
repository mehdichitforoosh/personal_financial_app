import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/dates/app_calendar.dart';
import '../../../../core/dates/calendar_system.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../report_strings.dart';

class ReportCashFlowChart extends StatelessWidget {
  const ReportCashFlowChart({
    required this.periods,
    required this.currencyCode,
    required this.granularity,
    required this.calendarSystem,
    required this.languageCode,
    super.key,
  });

  final List<ReportPeriodTotals> periods;
  final String currencyCode;
  final ReportGranularity granularity;
  final CalendarSystem calendarSystem;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    if (periods.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(strings.reportNoData),
        ),
      );
    }
    final theme = Theme.of(context);
    final maxAmount = periods.fold<int>(
      0,
      (max, item) =>
          math.max(max, math.max(item.incomeMinor, item.expenseMinor)),
    );
    final maxY = maxAmount == 0 ? 100.0 : 120.0;
    final labelStep = (periods.length / 6).ceil().clamp(1, periods.length);
    return Column(
      children: [
        SizedBox(
          height: 220,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              minY: 0,
              alignment: BarChartAlignment.spaceAround,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final isIncome = rodIndex == 0;
                    final label = isIncome
                        ? strings.reportIncomeLegend
                        : strings.reportExpenseLegend;
                    final amountMinor = isIncome
                        ? periods[group.x].incomeMinor
                        : periods[group.x].expenseMinor;
                    final formatted = MoneyFormatter.format(
                      amountMinor: amountMinor,
                      currencyCode: currencyCode,
                      languageCode: languageCode,
                    );
                    return BarTooltipItem(
                      '$label\n$formatted',
                      TextStyle(
                        color: theme.colorScheme.onInverseSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.4,
                  ),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 34,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 ||
                          index >= periods.length ||
                          index % labelStep != 0) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        space: 6,
                        child: Text(
                          _labelFor(periods[index].periodStart),
                          style: theme.textTheme.labelSmall,
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var index = 0; index < periods.length; index++)
                  BarChartGroupData(
                    x: index,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: maxAmount == 0
                            ? 0
                            : periods[index].incomeMinor.toDouble() /
                                  maxAmount *
                                  100,
                        color: theme.colorScheme.primary,
                        width: 7,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                      BarChartRodData(
                        toY: maxAmount == 0
                            ? 0
                            : periods[index].expenseMinor.toDouble() /
                                  maxAmount *
                                  100,
                        color: theme.colorScheme.error,
                        width: 7,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          runSpacing: 8,
          children: [
            _Legend(
              color: theme.colorScheme.primary,
              label: strings.reportIncomeLegend,
            ),
            _Legend(
              color: theme.colorScheme.error,
              label: strings.reportExpenseLegend,
            ),
          ],
        ),
      ],
    );
  }

  String _labelFor(DateTime date) {
    if (granularity == ReportGranularity.yearly) {
      return formatAppDate(
        date,
        languageCode: languageCode,
        calendarSystem: calendarSystem,
      ).split('/').first;
    }
    if (granularity == ReportGranularity.monthly) {
      return formatAppMonth(
        date,
        languageCode: languageCode,
        calendarSystem: calendarSystem,
      );
    }
    final formatted = formatAppDate(
      date,
      languageCode: languageCode,
      calendarSystem: calendarSystem,
    );
    final parts = formatted.split('/');
    return parts.length >= 2
        ? '${parts[parts.length - 2]}/${parts.last}'
        : formatted;
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CircleAvatar(radius: 5, backgroundColor: color),
      const SizedBox(width: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}
