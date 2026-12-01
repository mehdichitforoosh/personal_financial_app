import 'category.dart';

abstract interface class CategoryRepository {
  Future<List<Category>> getCategories({CategoryType? type});

  Future<Category?> getCategoryById(String id);

  Future<void> createCategory(Category category);

  Future<void> updateCategory({
    required String id,
    required String nameFa,
    required String nameEn,
    required CategoryType type,
  });

  Future<void> archiveCategory(String id);
}

class CategoryNameConflictException implements Exception {
  const CategoryNameConflictException();

  @override
  String toString() => 'A category with this name already exists.';
}

class CategoryUnavailableException implements Exception {
  const CategoryUnavailableException();

  @override
  String toString() => 'The category does not exist or cannot be changed.';
}
