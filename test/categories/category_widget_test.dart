import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_financial_app/core/localizations/persian_localizations.dart';
import 'package:personal_financial_app/features/categories/domain/category.dart';
import 'package:personal_financial_app/features/categories/domain/category_repository.dart';
import 'package:personal_financial_app/features/categories/presentation/categories_screen.dart';
import 'package:personal_financial_app/features/categories/presentation/category_form_screen.dart';
import 'package:personal_financial_app/features/categories/providers/category_providers.dart';

void main() {
  testWidgets('creates, edits, and archives a custom category in Persian', (
    tester,
  ) async {
    final repository = _FakeCategoryRepository();
    final router = GoRouter(
      initialLocation: '/categories',
      routes: [
        GoRoute(
          path: '/categories',
          builder: (context, state) => const CategoriesScreen(),
        ),
        GoRoute(
          path: '/categories/new',
          builder: (context, state) => const CategoryFormScreen(),
        ),
        GoRoute(
          path: '/categories/:categoryId/edit',
          builder: (context, state) => CategoryFormScreen(
            categoryId: state.pathParameters['categoryId']!,
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoryRepositoryProvider.overrideWithValue(repository),
          categoriesProvider.overrideWith(
            (ref) => ref.watch(categoryRepositoryProvider).getCategories(),
          ),
          categoryProvider.overrideWith(
            (ref, id) =>
                ref.watch(categoryRepositoryProvider).getCategoryById(id),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
          localizationsDelegates: const [
            CustomPersianMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('دسته‌بندی‌ها'), findsOneWidget);
    expect(find.text('خوراک'), findsOneWidget);

    await tester.tap(find.text('افزودن دسته‌بندی'));
    await tester.pumpAndSettle();
    expect(find.text('نام فارسی'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'آموزش');
    await tester.enterText(fields.at(1), 'Learning');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    final created = repository.categories.singleWhere(
      (category) => category.nameFa == 'آموزش',
    );
    expect(created.nameEn, 'Learning');
    expect(find.text('آموزش'), findsOneWidget);

    await tester.tap(find.byTooltip('اقدامات دسته‌بندی'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ویرایش دسته‌بندی'));
    await tester.pumpAndSettle();
    final editFields = find.byType(TextFormField);
    await tester.enterText(editFields.at(0), 'یادگیری');
    await tester.enterText(editFields.at(1), 'Study');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(
      repository.categories
          .singleWhere((category) => category.id == created.id)
          .nameEn,
      'Study',
    );
    expect(find.text('یادگیری'), findsOneWidget);

    await tester.tap(find.byTooltip('اقدامات دسته‌بندی'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('بایگانی دسته‌بندی'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('سوابق تراکنش‌ها حفظ خواهند شد'),
      findsOneWidget,
    );
    await tester.tap(find.text('بایگانی دسته‌بندی').last);
    await tester.pumpAndSettle();
    expect(
      repository.categories
          .singleWhere((category) => category.id == created.id)
          .isArchived,
      isTrue,
    );
    expect(find.text('بایگانی‌شده'), findsOneWidget);
  });

  testWidgets('requires both localized names', (tester) async {
    final router = GoRouter(
      initialLocation: '/category',
      routes: [
        GoRoute(
          path: '/category',
          builder: (context, state) => const CategoryFormScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
          localizationsDelegates: const [
            CustomPersianMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(find.text('نام فارسی و انگلیسی را وارد کنید.'), findsNWidgets(2));
  });

  testWidgets('shows a localized duplicate-name validation error', (
    tester,
  ) async {
    final repository = _FakeCategoryRepository();
    repository.categories.add(
      const Category(
        id: 'existing-custom',
        nameFa: 'قبوض',
        nameEn: 'Bills',
        type: CategoryType.expense,
        isSystem: false,
        isArchived: false,
      ),
    );
    final router = GoRouter(
      initialLocation: '/category',
      routes: [
        GoRoute(
          path: '/category',
          builder: (context, state) => const CategoryFormScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [categoryRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(
          locale: const Locale('fa', 'IR'),
          supportedLocales: const [Locale('en'), Locale('fa', 'IR')],
          localizationsDelegates: const [
            CustomPersianMaterialLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'قبوض دیگر');
    await tester.enterText(fields.at(1), ' bills ');
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();

    expect(
      find.text('این نام برای این نوع دسته‌بندی قبلاً استفاده شده است.'),
      findsOneWidget,
    );
  });
}

class _FakeCategoryRepository implements CategoryRepository {
  final List<Category> categories = [
    const Category(
      id: 'expense_food',
      nameFa: 'خوراک',
      nameEn: 'Food',
      type: CategoryType.expense,
      isSystem: true,
      isArchived: false,
    ),
  ];

  @override
  Future<void> createCategory(Category category) async {
    if (categories.any(
      (existing) =>
          existing.type == category.type &&
          !existing.isSystem &&
          !existing.isArchived &&
          (existing.nameFa.toLowerCase() ==
                  category.nameFa.trim().toLowerCase() ||
              existing.nameEn.toLowerCase() ==
                  category.nameEn.trim().toLowerCase()),
    )) {
      throw const CategoryNameConflictException();
    }
    categories.add(
      Category(
        id: 'custom-${categories.length}',
        nameFa: category.nameFa.trim(),
        nameEn: category.nameEn.trim(),
        type: category.type,
        isSystem: false,
        isArchived: false,
      ),
    );
  }

  @override
  Future<void> archiveCategory(String id) async {
    final index = categories.indexWhere((category) => category.id == id);
    final category = categories[index];
    categories[index] = Category(
      id: category.id,
      nameFa: category.nameFa,
      nameEn: category.nameEn,
      type: category.type,
      isSystem: category.isSystem,
      isArchived: true,
    );
  }

  @override
  Future<List<Category>> getCategories({CategoryType? type}) async => categories
      .where((category) => type == null || category.type == type)
      .toList();

  @override
  Future<Category?> getCategoryById(String id) async {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Future<void> updateCategory({
    required String id,
    required String nameFa,
    required String nameEn,
    required CategoryType type,
  }) async {
    final index = categories.indexWhere((category) => category.id == id);
    categories[index] = Category(
      id: id,
      nameFa: nameFa.trim(),
      nameEn: nameEn.trim(),
      type: type,
      isSystem: false,
      isArchived: false,
    );
  }
}
