import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/utils/farsi_digits.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../../settings/providers/settings_providers.dart';
import '../../transactions/domain/transaction_report.dart';
import '../providers/report_providers.dart';
import 'report_strings.dart';
import 'widgets/report_cash_flow_chart.dart';
import 'widgets/report_category_bubbles.dart';
import 'widgets/report_expense_pie_chart.dart';
import 'widgets/report_metric_cards.dart';
import 'widgets/report_savings_gauge.dart';

enum _ReportRange { daily, weekly, monthly, yearly, custom }

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  late DateTime _startDate;
  late DateTime _endDate;
  _ReportRange _range = _ReportRange.monthly;
  String? _selectedCurrency;

  @override
  void initState() {
    super.initState();
    final today = _dateOnly(DateTime.now());
    _endDate = today;
    _startDate = DateTime(today.year, today.month);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final reportStrings = strings;
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final query = TransactionReportQuery(
      startDate: _startDate,
      endDate: _endDate,
      granularity: _granularity,
    );
    final report = ref.watch(transactionReportProvider(query));
    final languageCode = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(strings.reports)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            strings.reportsDescription,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          _buildRangeSelector(reportStrings),
          const SizedBox(height: 12),
          if (_range == _ReportRange.custom) ...[
            Text(
              reportStrings.reportCustomRangeHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
          ],
          _buildDateRangeButton(reportStrings, calendarSystem, languageCode),
          const SizedBox(height: 8),
          report.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => DashboardErrorState(
              title: reportStrings.couldNotLoadReport,
              retryLabel: strings.retry,
              message: error.toString(),
              onRetry: () => ref.invalidate(transactionReportProvider(query)),
            ),
            data: (data) => _buildReport(
              data,
              strings: reportStrings,
              calendarSystem: calendarSystem,
              languageCode: languageCode,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeSelector(AppStrings strings) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final range in _ReportRange.values)
          ChoiceChip(
            label: Text(_rangeLabel(strings, range)),
            selected: _range == range,
            onSelected: (_) => range == _ReportRange.custom
                ? _chooseCustomRange()
                : _selectRange(range),
          ),
      ],
    );
  }

  Widget _buildDateRangeButton(
    AppStrings strings,
    CalendarSystem calendarSystem,
    String languageCode,
  ) {
    return OutlinedButton.icon(
      onPressed: _chooseCustomRange,
      icon: const Icon(EneftyIcons.calendar_outline),
      label: Text(
        '${formatAppDate(_startDate, languageCode: languageCode, calendarSystem: calendarSystem)}'
        ' — '
        '${formatAppDate(_endDate, languageCode: languageCode, calendarSystem: calendarSystem)}',
      ),
    );
  }

  Widget _buildReport(
    TransactionReport report, {
    required AppStrings strings,
    required CalendarSystem calendarSystem,
    required String languageCode,
  }) {
    if (report.totals.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 32),
        child: Center(child: Text(strings.reportNoData)),
      );
    }

    final currencyCode = report.currencyCodes.contains(_selectedCurrency)
        ? _selectedCurrency!
        : report.currencyCodes.first;
    final totals = report.totalsFor(currencyCode)!;
    final periods = report.periodsFor(currencyCode);
    final expenses = report.expensesFor(currencyCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: currencyCode,
          decoration: InputDecoration(labelText: strings.currency),
          items: [
            for (final code in report.currencyCodes)
              DropdownMenuItem(
                value: code,
                child: Text('${strings.currencyName(code)} ($code)'),
              ),
          ],
          onChanged: (value) => setState(() => _selectedCurrency = value),
        ),
        const SizedBox(height: 12),
        ReportMetricCards(totals: totals, languageCode: languageCode),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(EneftyIcons.receipt_item_outline),
            title: Text(strings.reportTransactionCount),
            trailing: Text(localizeNumber(totals.transactionCount, languageCode)),
          ),
        ),
        _ReportSectionCard(
          title: strings.reportSavingsRate,
          child: ReportSavingsGauge(totals: totals),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              strings.reportCurrencyDisclosure,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (expenses.isNotEmpty) ...[
          ReportCategoryBubbles(
            expenses: expenses,
            currencyCode: currencyCode,
            languageCode: languageCode,
          ),
          const SizedBox(height: 16),
        ],
        _ReportSectionCard(
          title: strings.reportCashFlow,
          child: ReportCashFlowChart(
            periods: periods,
            currencyCode: currencyCode,
            granularity: _granularity,
            calendarSystem: calendarSystem,
            languageCode: languageCode,
          ),
        ),
        const SizedBox(height: 12),
        _ReportSectionCard(
          title: strings.reportExpenseBreakdown,
          child: ReportExpensePieChart(
            expenses: expenses,
            currencyCode: currencyCode,
            languageCode: languageCode,
          ),
        ),
      ],
    );
  }

  Future<void> _chooseCustomRange() async {
    final calendarSystem =
        ref.read(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final today = _dateOnly(DateTime.now());
    final start = await showAppDatePicker(
      context: context,
      calendarSystem: calendarSystem,
      initialDate: _startDate,
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (start == null || !mounted) return;
    final end = await showAppDatePicker(
      context: context,
      calendarSystem: calendarSystem,
      initialDate: _endDate.isBefore(start) ? start : _endDate,
      firstDate: start,
      lastDate: today,
    );
    if (end == null || !mounted) return;
    setState(() {
      _range = _ReportRange.custom;
      _startDate = _dateOnly(start);
      _endDate = _dateOnly(end);
      _selectedCurrency = null;
    });
  }

  void _selectRange(_ReportRange range) {
    if (range == _ReportRange.custom) {
      setState(() => _range = range);
      return;
    }
    final today = _dateOnly(DateTime.now());
    final start = switch (range) {
      _ReportRange.daily => _dateOnly(today.subtract(const Duration(days: 29))),
      _ReportRange.weekly => _dateOnly(
        today.subtract(const Duration(days: 83)),
      ),
      _ReportRange.monthly => DateTime(today.year, today.month - 11),
      _ReportRange.yearly => DateTime(today.year - 4),
      _ReportRange.custom => _startDate,
    };
    setState(() {
      _range = range;
      _startDate = start;
      _endDate = today;
      _selectedCurrency = null;
    });
  }

  ReportGranularity get _granularity => switch (_range) {
    _ReportRange.daily => ReportGranularity.daily,
    _ReportRange.weekly => ReportGranularity.weekly,
    _ReportRange.monthly => ReportGranularity.monthly,
    _ReportRange.yearly => ReportGranularity.yearly,
    _ReportRange.custom => _customGranularity,
  };

  ReportGranularity get _customGranularity {
    final start = DateTime.utc(
      _startDate.year,
      _startDate.month,
      _startDate.day,
    );
    final end = DateTime.utc(_endDate.year, _endDate.month, _endDate.day);
    final days = end.difference(start).inDays + 1;
    if (days <= 45) return ReportGranularity.daily;
    if (days <= 180) return ReportGranularity.weekly;
    if (days <= 1095) return ReportGranularity.monthly;
    return ReportGranularity.yearly;
  }

  String _rangeLabel(AppStrings strings, _ReportRange range) => switch (range) {
    _ReportRange.daily => strings.reportDaily,
    _ReportRange.weekly => strings.reportWeekly,
    _ReportRange.monthly => strings.reportMonthly,
    _ReportRange.yearly => strings.reportYearly,
    _ReportRange.custom => strings.reportCustom,
  };

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

class _ReportSectionCard extends StatelessWidget {
  const _ReportSectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}
