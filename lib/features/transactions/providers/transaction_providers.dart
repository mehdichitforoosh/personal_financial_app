import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_transaction_repository.dart';
import '../domain/create_financial_transaction.dart';
import '../domain/create_split_expense.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_kind.dart';
import '../domain/transaction_repository.dart';

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return SqliteTransactionRepository(DatabaseHelper.instance);
});

final createTransactionProvider = Provider<CreateFinancialTransaction>((ref) {
  return CreateFinancialTransaction(ref.watch(transactionRepositoryProvider));
});

final createSplitExpenseProvider = Provider<CreateSplitExpense>((ref) {
  return CreateSplitExpense(ref.watch(createTransactionProvider));
});

final transactionCategoriesProvider =
    FutureProvider.family<List<TransactionCategory>, TransactionKind>(
      (ref, kind) =>
          ref.watch(transactionRepositoryProvider).getCategories(kind),
    );
