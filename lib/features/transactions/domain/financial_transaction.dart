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
    this.correctionOfTransactionId,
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
  final String? correctionOfTransactionId;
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
    this.otherAccountName,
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
  final String? otherAccountName;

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

class TransactionHistoryFilter {
  const TransactionHistoryFilter({
    this.query,
    this.kind,
    this.accountId,
    this.categoryId,
    this.currencyCode,
    this.fromDate,
    this.toDate,
    this.minimumAmountMinor,
    this.maximumAmountMinor,
    this.limit = 100,
    this.offset = 0,
  });

  final String? query;
  final TransactionKind? kind;
  final String? accountId;
  final String? categoryId;
  final String? currencyCode;
  final DateTime? fromDate;
  final DateTime? toDate;
  final int? minimumAmountMinor;
  final int? maximumAmountMinor;
  final int limit;
  final int offset;

  @override
  bool operator ==(Object other) =>
      other is TransactionHistoryFilter &&
      other.query == query &&
      other.kind == kind &&
      other.accountId == accountId &&
      other.categoryId == categoryId &&
      other.currencyCode == currencyCode &&
      other.fromDate == fromDate &&
      other.toDate == toDate &&
      other.minimumAmountMinor == minimumAmountMinor &&
      other.maximumAmountMinor == maximumAmountMinor &&
      other.limit == limit &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(
    query,
    kind,
    accountId,
    categoryId,
    currencyCode,
    fromDate,
    toDate,
    minimumAmountMinor,
    maximumAmountMinor,
    limit,
    offset,
  );
}
