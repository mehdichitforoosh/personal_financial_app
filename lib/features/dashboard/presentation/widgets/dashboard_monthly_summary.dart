import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/dates/calendar_system.dart';
import '../../../../core/localizations/app_strings.dart';
import '../../../reports/presentation/report_strings.dart';
import '../../../reports/presentation/widgets/report_cash_flow_chart.dart';
import '../../../reports/presentation/widgets/report_expense_pie_chart.dart';
import '../../../reports/presentation/widgets/report_metric_cards.dart';
import '../../../transactions/domain/transaction_report.dart';
import '../../../settings/providers/settings_providers.dart';
import '../../providers/dashboard_providers.dart';
import 'dashboard_error_state.dart';

class DashboardMonthlySummary extends ConsumerStatefulWidget {
  const DashboardMonthlySummary({super.key});

  @override
  ConsumerState<DashboardMonthlySummary> createState() =>
      _DashboardMonthlySummaryState();
}

class _DashboardMonthlySummaryState
    extends ConsumerState<DashboardMonthlySummary> {
  String? _selectedCurrency;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final report = ref.watch(dashboardReportProvider);
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final languageCode = Localizations.localeOf(context).languageCode;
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
        report.when(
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
            onRetry: () => ref.invalidate(dashboardReportProvider),
          ),
          data: (data) {
            if (data.totals.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(strings.noMonthlyTransactions),
                ),
              );
            }
            final currencyCode = data.currencyCodes.contains(_selectedCurrency)
                ? _selectedCurrency!
                : data.currencyCodes.first;
            final totals = data.totalsFor(currencyCode)!;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (data.currencyCodes.length > 1)
                      DropdownButtonFormField<String>(
                        initialValue: currencyCode,
                        decoration: InputDecoration(
                          labelText: strings.currency,
                        ),
                        items: [
                          for (final code in data.currencyCodes)
                            DropdownMenuItem(
                              value: code,
                              child: Text(
                                '${strings.currencyName(code)} ($code)',
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _selectedCurrency = value),
                      )
                    else
                      Text(
                        '${strings.currencyName(currencyCode)} ($currencyCode)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    const SizedBox(height: 12),
                    ReportMetricCards(
                      totals: totals,
                      languageCode: languageCode,
                    ),
                    const SizedBox(height: 8),
                    ReportCashFlowChart(
                      periods: data.periodsFor(currencyCode),
                      currencyCode: currencyCode,
                      granularity: ReportGranularity.daily,
                      calendarSystem: calendarSystem,
                      languageCode: languageCode,
                    ),
                    const SizedBox(height: 12),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(strings.reportExpenseBreakdown),
                      children: [
                        ReportExpensePieChart(
                          expenses: data.expensesFor(currencyCode),
                          currencyCode: currencyCode,
                          languageCode: languageCode,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.monthlyCurrencyDisclosure,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
