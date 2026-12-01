import 'category_repository.dart';

class ArchiveCategory {
  const ArchiveCategory(this._repository);

  final CategoryRepository _repository;

  Future<void> call(String id) => _repository.archiveCategory(id);
}
