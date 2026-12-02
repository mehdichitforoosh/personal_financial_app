enum ReportGranularity { daily, weekly, monthly, yearly }

class TransactionReportQuery {
  const TransactionReportQuery({
    required this.startDate,
    required this.endDate,
    required this.granularity,
  });

  final DateTime startDate;
  final DateTime endDate;
  final ReportGranularity granularity;

  @override
  bool operator ==(Object other) =>
      other is TransactionReportQuery &&
      other.startDate == startDate &&
      other.endDate == endDate &&
      other.granularity == granularity;

  @override
  int get hashCode => Object.hash(startDate, endDate, granularity);
}

class TransactionReport {
  const TransactionReport({
    required this.totals,
    required this.periods,
    required this.expensesByCategory,
  });

  final List<ReportCurrencyTotals> totals;
  final List<ReportPeriodTotals> periods;
  final List<ReportCategoryExpense> expensesByCategory;

  List<String> get currencyCodes =>
      totals.map((item) => item.currencyCode).toList(growable: false);

  ReportCurrencyTotals? totalsFor(String currencyCode) {
    for (final item in totals) {
      if (item.currencyCode == currencyCode) return item;
    }
    return null;
  }

  List<ReportPeriodTotals> periodsFor(String currencyCode) => periods
      .where((item) => item.currencyCode == currencyCode)
      .toList(growable: false);

  List<ReportCategoryExpense> expensesFor(String currencyCode) =>
      expensesByCategory
          .where((item) => item.currencyCode == currencyCode)
          .toList(growable: false);
}

class ReportCurrencyTotals {
  const ReportCurrencyTotals({
    required this.currencyCode,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.transactionCount,
  });

  final String currencyCode;
  final int incomeMinor;
  final int expenseMinor;
  final int transactionCount;

  BigInt get netMinor => BigInt.from(incomeMinor) - BigInt.from(expenseMinor);
}

class ReportPeriodTotals {
  const ReportPeriodTotals({
    required this.periodStart,
    required this.currencyCode,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final DateTime periodStart;
  final String currencyCode;
  final int incomeMinor;
  final int expenseMinor;
}

class ReportCategoryExpense {
  const ReportCategoryExpense({
    required this.categoryId,
    required this.categoryNameFa,
    required this.categoryNameEn,
    required this.currencyCode,
    required this.amountMinor,
  });

  final String categoryId;
  final String categoryNameFa;
  final String categoryNameEn;
  final String currencyCode;
  final int amountMinor;

  String nameFor(String languageCode) =>
      languageCode == 'fa' ? categoryNameFa : categoryNameEn;
}
