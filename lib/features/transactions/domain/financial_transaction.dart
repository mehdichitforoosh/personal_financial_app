import 'transaction_kind.dart';

class FinancialTransaction {
  const FinancialTransaction({
    required this.id,
    required this.kind,
    required this.accountId,
    required this.categoryId,
    required this.amountMinor,
    required this.currencyCode,
    required this.occurredAt,
    this.payee,
    this.note,
    this.splits = const [],
  });

  final String id;
  final TransactionKind kind;
  final String accountId;
  final String? categoryId;
  final int amountMinor;
  final String currencyCode;
  final DateTime occurredAt;
  final String? payee;
  final String? note;
  final List<TransactionSplit> splits;
}

class TransactionSplit {
  const TransactionSplit({required this.categoryId, required this.amountMinor});

  final String categoryId;
  final int amountMinor;
}

class RecentTransaction {
  const RecentTransaction({
    required this.id,
    required this.kind,
    required this.amountMinor,
    required this.currencyCode,
    required this.accountName,
    required this.categoryNameFa,
    required this.categoryNameEn,
    required this.occurredAt,
    this.isSplit = false,
  });

  final String id;
  final TransactionKind kind;
  final int amountMinor;
  final String currencyCode;
  final String accountName;
  final String categoryNameFa;
  final String categoryNameEn;
  final DateTime occurredAt;
  final bool isSplit;

  String categoryNameFor(String languageCode) =>
      languageCode == 'fa' ? categoryNameFa : categoryNameEn;
}

class MonthlyTransactionTotals {
  const MonthlyTransactionTotals({
    required this.currencyCode,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String currencyCode;
  final int incomeMinor;
  final int expenseMinor;
}
