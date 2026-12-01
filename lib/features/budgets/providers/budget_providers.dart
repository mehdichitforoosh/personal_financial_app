import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_budget_repository.dart';
import '../domain/archive_budget.dart';
import '../domain/budget_repository.dart';
import '../domain/create_budget.dart';
import '../domain/monthly_budget.dart';
import '../domain/update_budget.dart';

final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => SqliteBudgetRepository(DatabaseHelper.instance),
);

final budgetsProvider = FutureProvider<List<MonthlyBudget>>(
  (ref) => ref.watch(budgetRepositoryProvider).getBudgets(),
);

final currentMonthBudgetsProvider = FutureProvider<List<MonthlyBudget>>(
  (ref) => ref
      .watch(budgetRepositoryProvider)
      .getCurrentBudgets(now: DateTime.now()),
);

final budgetProvider = FutureProvider.family<MonthlyBudget?, String>(
  (ref, id) => ref.watch(budgetRepositoryProvider).getBudget(id),
);

final budgetCurrenciesProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(budgetRepositoryProvider).getActiveCurrencies(),
);

final budgetCategoriesProvider = FutureProvider<List<BudgetCategoryChoice>>(
  (ref) => ref.watch(budgetRepositoryProvider).getActiveExpenseCategories(),
);

final createBudgetProvider = Provider<CreateBudget>(
  (ref) => CreateBudget(ref.watch(budgetRepositoryProvider)),
);

final updateBudgetProvider = Provider<UpdateBudget>(
  (ref) => UpdateBudget(ref.watch(budgetRepositoryProvider)),
);

final archiveBudgetProvider = Provider<ArchiveBudget>(
  (ref) => ArchiveBudget(ref.watch(budgetRepositoryProvider)),
);

void invalidateBudgetQueries(WidgetRef ref, {String? budgetId}) {
  ref.invalidate(budgetsProvider);
  ref.invalidate(currentMonthBudgetsProvider);
  if (budgetId != null) ref.invalidate(budgetProvider(budgetId));
}
