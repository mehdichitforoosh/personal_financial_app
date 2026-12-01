import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/providers/budget_providers.dart';
import '../../../core/storage/database/database_helper.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/sqlite_category_repository.dart';
import '../domain/archive_category.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';
import '../domain/create_category.dart';
import '../domain/update_category.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => SqliteCategoryRepository(DatabaseHelper.instance),
);

final categoriesProvider = FutureProvider<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).getCategories(),
);

final categoryProvider = FutureProvider.family<Category?, String>(
  (ref, id) => ref.watch(categoryRepositoryProvider).getCategoryById(id),
);

final createCategoryProvider = Provider<CreateCategory>(
  (ref) => CreateCategory(ref.watch(categoryRepositoryProvider)),
);

final updateCategoryProvider = Provider<UpdateCategory>(
  (ref) => UpdateCategory(ref.watch(categoryRepositoryProvider)),
);

final archiveCategoryProvider = Provider<ArchiveCategory>(
  (ref) => ArchiveCategory(ref.watch(categoryRepositoryProvider)),
);

void invalidateCategoryQueries(WidgetRef ref, {String? categoryId}) {
  ref.invalidate(categoriesProvider);
  ref.invalidate(transactionCategoriesProvider);
  ref.invalidate(budgetsProvider);
  if (categoryId != null) ref.invalidate(categoryProvider(categoryId));
}
