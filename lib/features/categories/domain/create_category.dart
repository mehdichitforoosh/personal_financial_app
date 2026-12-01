import 'category.dart';
import 'category_repository.dart';

class CreateCategory {
  const CreateCategory(this._repository);

  final CategoryRepository _repository;

  Future<void> call({
    required String nameFa,
    required String nameEn,
    required CategoryType type,
  }) {
    return _repository.createCategory(
      Category(
        id: '',
        nameFa: nameFa.trim(),
        nameEn: nameEn.trim(),
        type: type,
        isSystem: false,
        isArchived: false,
      ),
    );
  }
}
