import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_category.dart';
import '../../transactions/domain/transaction_kind.dart';
import '../../transactions/providers/transaction_providers.dart';

final transactionHistoryProvider = FutureProvider<List<RecentTransaction>>((
  ref,
) {
  return ref.watch(transactionRepositoryProvider).getHistory();
});

final filteredTransactionHistoryProvider =
    FutureProvider.family<List<RecentTransaction>, TransactionHistoryFilter>((
      ref,
      filter,
    ) {
      return ref
          .watch(transactionRepositoryProvider)
          .searchTransactions(filter);
    });

final allTransactionCategoriesProvider =
    FutureProvider<List<TransactionCategory>>((ref) async {
      final repository = ref.watch(transactionRepositoryProvider);
      final income = await repository.getCategories(TransactionKind.income);
      final expense = await repository.getCategories(TransactionKind.expense);
      return [...income, ...expense];
    });
