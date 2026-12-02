import 'financial_transaction.dart';
import 'transaction_category.dart';
import 'transaction_kind.dart';
import 'transaction_report.dart';

abstract interface class TransactionRepository {
  Future<void> create(FinancialTransaction transaction);

  Future<FinancialTransaction?> getTransaction(String id);

  Future<void> correct(
    String originalTransactionId,
    FinancialTransaction correction,
  );

  Future<List<TransactionCategory>> getCategories(TransactionKind kind);

  Future<List<RecentTransaction>> getRecent({int limit = 5});

  Future<List<RecentTransaction>> getHistory({int limit = 100});

  Future<List<RecentTransaction>> searchTransactions(
    TransactionHistoryFilter filter,
  );

  Future<List<MonthlyTransactionTotals>> getMonthlyCashFlow({
    required DateTime now,
  });

  Future<TransactionReport> getReport(TransactionReportQuery query);
}
