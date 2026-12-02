import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_report.dart';
import '../../transactions/providers/transaction_providers.dart';

final recentTransactionsProvider = FutureProvider<List<RecentTransaction>>((
  ref,
) {
  return ref.watch(transactionRepositoryProvider).getRecent();
});

final monthlyCashFlowProvider = FutureProvider<List<MonthlyTransactionTotals>>(
  (ref) => ref
      .watch(transactionRepositoryProvider)
      .getMonthlyCashFlow(now: DateTime.now()),
);

final dashboardReportQueryProvider = Provider<TransactionReportQuery>((ref) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return TransactionReportQuery(
    startDate: DateTime(now.year, now.month),
    endDate: today,
    granularity: ReportGranularity.daily,
  );
});

final dashboardReportProvider = FutureProvider<TransactionReport>((ref) {
  return ref
      .watch(transactionRepositoryProvider)
      .getReport(ref.watch(dashboardReportQueryProvider));
});
