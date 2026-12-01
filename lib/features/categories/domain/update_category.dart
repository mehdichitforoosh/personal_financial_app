import 'category.dart';
import 'category_repository.dart';

class UpdateCategory {
  const UpdateCategory(this._repository);

  final CategoryRepository _repository;

  Future<void> call({
    required String id,
    required String nameFa,
    required String nameEn,
    required CategoryType type,
  }) {
    return _repository.updateCategory(
      id: id,
      nameFa: nameFa.trim(),
      nameEn: nameEn.trim(),
      type: type,
    );
  }
}
