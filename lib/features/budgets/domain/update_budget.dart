import 'budget_repository.dart';
import 'monthly_budget.dart';
import 'validate_budget.dart';

class UpdateBudget {
  UpdateBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call(String id, MonthlyBudgetDraft draft) async {
    validateBudgetDraft(draft);
    await _repository.updateBudget(id, draft);
  }
}
