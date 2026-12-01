import 'budget_repository.dart';
import 'monthly_budget.dart';
import 'validate_budget.dart';

class CreateBudget {
  CreateBudget(this._repository);

  final BudgetRepository _repository;

  Future<String> call(MonthlyBudgetDraft draft) async {
    validateBudgetDraft(draft);
    return _repository.createBudget(draft);
  }
}
