import 'monthly_budget.dart';

const sqliteIntegerMaximum = 9223372036854775807;

void validateBudgetDraft(MonthlyBudgetDraft draft) {
  if (draft.month.year < 1 || draft.month.year > 9999) {
    throw ArgumentError.value(draft.month, 'month', 'Invalid Gregorian month.');
  }
  if (draft.currencyCode.trim().isEmpty) {
    throw ArgumentError.value(
      draft.currencyCode,
      'currencyCode',
      'A currency is required.',
    );
  }
  final categoryIds = <String>{};
  for (final limit in draft.categoryLimits) {
    if (limit.categoryId.trim().isEmpty || !categoryIds.add(limit.categoryId)) {
      throw ArgumentError('Category assignments must be unique and valid.');
    }
    _validateLimit(limit.limitMinor, 'category limit');
  }
  final totalLimit = draft.totalLimitMinor;
  if (totalLimit != null) _validateLimit(totalLimit, 'total limit');
  if (totalLimit == null && draft.categoryLimits.isEmpty) {
    throw ArgumentError('Configure at least one budget limit.');
  }
}

void _validateLimit(int amount, String label) {
  if (amount <= 0 || amount > sqliteIntegerMaximum) {
    throw ArgumentError.value(amount, label, 'Limit must be a positive int64.');
  }
}
