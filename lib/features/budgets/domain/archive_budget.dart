import 'budget_repository.dart';

class ArchiveBudget {
  ArchiveBudget(this._repository);

  final BudgetRepository _repository;

  Future<void> call(String id) => _repository.archiveBudget(id);
}
