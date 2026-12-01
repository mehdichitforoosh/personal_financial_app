class BudgetCategoryLimit {
  const BudgetCategoryLimit({
    required this.categoryId,
    required this.limitMinor,
  });

  final String categoryId;
  final int limitMinor;
}

class MonthlyBudgetDraft {
  const MonthlyBudgetDraft({
    required this.month,
    required this.currencyCode,
    required this.totalLimitMinor,
    required this.categoryLimits,
  });

  final DateTime month;
  final String currencyCode;
  final int? totalLimitMinor;
  final List<BudgetCategoryLimit> categoryLimits;

  DateTime get normalizedMonth => DateTime(month.year, month.month);

  String get startDate =>
      '${month.year.toString().padLeft(4, '0')}-'
      '${month.month.toString().padLeft(2, '0')}-01';

  String get nextMonthDate {
    final nextMonth = DateTime(month.year, month.month + 1);
    return '${nextMonth.year.toString().padLeft(4, '0')}-'
        '${nextMonth.month.toString().padLeft(2, '0')}-01';
  }
}

class BudgetCategoryActual {
  const BudgetCategoryActual({
    required this.categoryId,
    required this.nameFa,
    required this.nameEn,
    required this.actualMinor,
    required this.limitMinor,
  });

  final String categoryId;
  final String nameFa;
  final String nameEn;
  final int actualMinor;
  final int? limitMinor;

  String nameFor(String languageCode) => languageCode == 'fa' ? nameFa : nameEn;
}

class MonthlyBudget {
  const MonthlyBudget({
    required this.id,
    required this.month,
    required this.currencyCode,
    required this.totalLimitMinor,
    required this.isArchived,
    required this.totalActualMinor,
    required this.categoryActuals,
  });

  final String id;
  final DateTime month;
  final String currencyCode;
  final int? totalLimitMinor;
  final bool isArchived;
  final int totalActualMinor;
  final List<BudgetCategoryActual> categoryActuals;

  bool get isEnded {
    final now = DateTime.now();
    return month.isBefore(DateTime(now.year, now.month));
  }
}
