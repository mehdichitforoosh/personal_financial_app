import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/domain/financial_transaction.dart';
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
