import 'monthly_budget.dart';

class BudgetCategoryChoice {
  const BudgetCategoryChoice({
    required this.id,
    required this.nameFa,
    required this.nameEn,
  });

  final String id;
  final String nameFa;
  final String nameEn;

  String nameFor(String languageCode) => languageCode == 'fa' ? nameFa : nameEn;
}

abstract interface class BudgetRepository {
  Future<List<MonthlyBudget>> getBudgets();

  Future<List<MonthlyBudget>> getCurrentBudgets({required DateTime now});

  Future<MonthlyBudget?> getBudget(String id);

  Future<List<String>> getActiveCurrencies();

  Future<List<BudgetCategoryChoice>> getActiveExpenseCategories();

  Future<String> createBudget(MonthlyBudgetDraft draft);

  Future<void> updateBudget(String id, MonthlyBudgetDraft draft);

  Future<void> archiveBudget(String id);
}
