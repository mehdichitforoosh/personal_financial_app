import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/budgets/domain/monthly_budget.dart';
import 'package:personal_financial_app/features/dashboard/presentation/widgets/dashboard_budget_progress.dart';
import 'package:personal_financial_app/features/dashboard/presentation/widgets/dashboard_monthly_summary.dart';
import 'package:personal_financial_app/features/dashboard/providers/dashboard_providers.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_report.dart';
import 'package:personal_financial_app/features/budgets/providers/budget_providers.dart';

void main() {
  testWidgets('monthly overview shows separate currency totals and MTD label', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardMonthlySummary(),
      loadCashFlow: () async => const [
        MonthlyTransactionTotals(
          currencyCode: 'IRR',
          incomeMinor: 1200,
          expenseMinor: 250,
        ),
        MonthlyTransactionTotals(
          currencyCode: 'USD',
          incomeMinor: 500,
          expenseMinor: 100,
        ),
      ],
    );

    expect(find.text('Income and expenses month to date'), findsOneWidget);
    expect(find.text('Month to date'), findsOneWidget);
    expect(find.text('Iranian rial (IRR)'), findsOneWidget);
    expect(find.textContaining('1,200 IRR'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('US dollar (USD)').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('5.00 USD'), findsOneWidget);
    expect(
      find.text(
        'Totals are shown separately for each currency; no currency conversion is performed.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('budget progress renders repository summary and currency scope', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardBudgetProgress(),
      loadBudgets: () async => [
        _budget(
          id: 'current-budget',
          currencyCode: 'USD',
          spent: 250,
          cap: 1000,
        ),
      ],
    );

    expect(find.text('This month’s budget progress'), findsOneWidget);
    expect(find.text('US dollar (USD)'), findsOneWidget);
    expect(find.textContaining('2.50 USD'), findsOneWidget);
    expect(find.textContaining('10.00 USD'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    expect(
      find.text(
        'Budget figures use the budget repository summary in USD only; other currencies are not converted.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Persian monthly totals use localized labels and digits', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardMonthlySummary(),
      locale: const Locale('fa', 'IR'),
      loadCashFlow: () async => const [
        MonthlyTransactionTotals(
          currencyCode: 'IRR',
          incomeMinor: 1234,
          expenseMinor: 0,
        ),
      ],
    );

    expect(find.text('درآمد و هزینه این ماه تا امروز'), findsOneWidget);
    expect(find.text('از ابتدای ماه تا امروز'), findsOneWidget);
    expect(find.textContaining('۱٬۲۳۴ ریال'), findsWidgets);
    expect(find.textContaining('هیچ تبدیل ارزی انجام نمی‌شود'), findsOneWidget);
  });

  testWidgets('Persian budget progress formats amounts and disclosure', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardBudgetProgress(),
      locale: const Locale('fa', 'IR'),
      loadBudgets: () async => [
        _budget(
          id: 'persian-budget',
          currencyCode: 'IRR',
          spent: 250,
          cap: 1000,
        ),
      ],
    );

    expect(find.text('پیشرفت بودجه این ماه'), findsOneWidget);
    expect(find.textContaining('۲۵۰ ریال'), findsWidgets);
    expect(find.textContaining('۱٬۰۰۰ ریال'), findsWidgets);
    expect(find.textContaining('فقط با واحد پول IRR'), findsOneWidget);
  });

  testWidgets('empty summaries show no-data and budgets CTA opens budgets', (
    tester,
  ) async {
    await _pump(
      tester,
      const DashboardMonthlySummary(),
      loadCashFlow: () async => [],
    );
    expect(
      find.text('No posted income or expenses this month yet.'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(
      tester,
      const DashboardBudgetProgress(),
      loadBudgets: () async => [],
    );
    expect(
      find.text('No active budget is configured for this month.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Manage budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Budget screen'), findsOneWidget);
  });

  testWidgets('monthly and budget states expose loading and localized errors', (
    tester,
  ) async {
    final cashFlow = Completer<List<MonthlyTransactionTotals>>();
    final budgets = Completer<List<MonthlyBudget>>();
    await _pump(
      tester,
      const Column(
        children: [DashboardMonthlySummary(), DashboardBudgetProgress()],
      ),
      loadCashFlow: () => cashFlow.future,
      loadBudgets: () => budgets.future,
    );
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    cashFlow.completeError(StateError('monthly test failure'));
    budgets.completeError(StateError('budget test failure'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the monthly summary.'), findsOneWidget);
    expect(find.text('Could not load budget progress.'), findsOneWidget);
    expect(find.text('Retry'), findsNWidgets(2));
  });
}

TransactionReport _reportFromMonthlyTotals(
  List<MonthlyTransactionTotals> items,
) {
  final today = DateTime.now();
  final date = DateTime(today.year, today.month, today.day);
  return TransactionReport(
    totals: [
      for (final item in items)
        ReportCurrencyTotals(
          currencyCode: item.currencyCode,
          incomeMinor: item.incomeMinor,
          expenseMinor: item.expenseMinor,
          transactionCount: 0,
        ),
    ],
    periods: [
      for (final item in items)
        ReportPeriodTotals(
          periodStart: date,
          currencyCode: item.currencyCode,
          incomeMinor: item.incomeMinor,
          expenseMinor: item.expenseMinor,
        ),
    ],
    expensesByCategory: const [],
  );
}

MonthlyBudget _budget({
  required String id,
  required String currencyCode,
  required int spent,
  required int cap,
}) => MonthlyBudget(
  id: id,
  month: DateTime(2026, 12),
  currencyCode: currencyCode,
  totalLimitMinor: cap,
  isArchived: false,
  totalActualMinor: spent,
  categoryActuals: const [
    BudgetCategoryActual(
      categoryId: 'food',
      nameFa: 'خوراک',
      nameEn: 'Food',
      actualMinor: 80,
      limitMinor: 200,
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  Locale locale = const Locale('en'),
  Future<List<MonthlyTransactionTotals>> Function()? loadCashFlow,
  Future<List<MonthlyBudget>> Function()? loadBudgets,
}) async {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => SingleChildScrollView(child: screen),
      ),
      GoRoute(
        path: '/budgets',
        builder: (context, state) =>
            const Scaffold(body: Text('Budget screen')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (loadCashFlow != null)
          dashboardReportProvider.overrideWith(
            (ref) => loadCashFlow().then(_reportFromMonthlyTotals),
          ),
        if (loadBudgets != null)
          currentMonthBudgetsProvider.overrideWith((ref) => loadBudgets()),
      ],
      child: MaterialApp.router(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
        localizationsDelegates: const [
          CustomPersianMaterialLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}
