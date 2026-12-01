import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/migration_runner.dart';
import 'package:personal_financial_app/core/storage/database/tables/category_table.dart';
import 'package:personal_financial_app/features/categories/data/sqlite_category_repository.dart';
import 'package:personal_financial_app/features/categories/domain/category.dart';
import 'package:personal_financial_app/features/categories/domain/category_repository.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteCategoryRepository repository;

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    repository = SqliteCategoryRepository(databaseHelper);
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  test('creates custom category and trims both localized names', () async {
    await repository.createCategory(
      const Category(
        id: '',
        nameFa: '  آموزش  ',
        nameEn: '  Learning  ',
        type: CategoryType.expense,
        isSystem: false,
        isArchived: false,
      ),
    );

    final category = (await repository.getCategories()).singleWhere(
      (item) => item.nameEn == 'Learning',
    );
    expect(category.nameFa, 'آموزش');
    expect(category.nameEn, 'Learning');
    expect(category.isSystem, isFalse);
    expect(category.isArchived, isFalse);
    expect(category.id, isNotEmpty);
  });

  test('rejects duplicate names case-insensitively within type', () async {
    await repository.createCategory(
      const Category(
        id: '',
        nameFa: 'سرگرمی',
        nameEn: 'Leisure',
        type: CategoryType.expense,
        isSystem: false,
        isArchived: false,
      ),
    );

    await expectLater(
      repository.createCategory(
        const Category(
          id: '',
          nameFa: 'فیلم',
          nameEn: '  leisure ',
          type: CategoryType.expense,
          isSystem: false,
          isArchived: false,
        ),
      ),
      throwsA(isA<CategoryNameConflictException>()),
    );
    await expectLater(
      repository.createCategory(
        const Category(
          id: '',
          nameFa: 'سرگرمی',
          nameEn: 'Entertainment',
          type: CategoryType.income,
          isSystem: false,
          isArchived: false,
        ),
      ),
      completes,
    );
  });

  test(
    'concurrent duplicate creation is serialized and schema constrained',
    () async {
      final results = await Future.wait([
        for (final name in ['Bills', ' bills '])
          repository
              .createCategory(
                Category(
                  id: '',
                  nameFa: name,
                  nameEn: name,
                  type: CategoryType.expense,
                  isSystem: false,
                  isArchived: false,
                ),
              )
              .then((_) => true, onError: (_) => false),
      ]);
      expect(results.where((created) => created), hasLength(1));

      final database = await databaseHelper.db;
      await expectLater(
        database.insert(CategoryTable.tableName, {
          CategoryTable.id: 'duplicate-index-row',
          CategoryTable.nameFa: 'دیگر',
          CategoryTable.nameEn: 'BILLS',
          CategoryTable.type: 'expense',
          CategoryTable.isSystem: 0,
          CategoryTable.isArchived: 0,
          CategoryTable.createdAt: '2026-12-01T00:00:00.000Z',
        }),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test(
    'updates custom categories and rejects empty normalized names',
    () async {
      await repository.createCategory(
        const Category(
          id: '',
          nameFa: 'سفر',
          nameEn: 'Travel',
          type: CategoryType.expense,
          isSystem: false,
          isArchived: false,
        ),
      );
      final category = (await repository.getCategories()).singleWhere(
        (item) => item.nameEn == 'Travel',
      );
      await repository.updateCategory(
        id: category.id,
        nameFa: '  گردش  ',
        nameEn: '  Outing  ',
        type: CategoryType.income,
      );

      final updated = await repository.getCategoryById(category.id);
      expect(updated?.nameFa, 'گردش');
      expect(updated?.nameEn, 'Outing');
      expect(updated?.type, CategoryType.income);
      await expectLater(
        repository.updateCategory(
          id: category.id,
          nameFa: '  ',
          nameEn: 'Outing',
          type: CategoryType.income,
        ),
        throwsArgumentError,
      );
    },
  );

  test('system categories cannot be edited or archived', () async {
    await expectLater(
      repository.updateCategory(
        id: 'expense_food',
        nameFa: 'خوراک',
        nameEn: 'Food',
        type: CategoryType.expense,
      ),
      throwsA(isA<CategoryUnavailableException>()),
    );
    await expectLater(
      repository.archiveCategory('expense_food'),
      throwsA(isA<CategoryUnavailableException>()),
    );
    expect(
      (await repository.getCategoryById('expense_food'))?.isArchived,
      isFalse,
    );
  });

  test(
    'archive preserves transaction category reference and history',
    () async {
      await repository.createCategory(
        const Category(
          id: '',
          nameFa: 'تفریح',
          nameEn: 'Fun',
          type: CategoryType.expense,
          isSystem: false,
          isArchived: false,
        ),
      );
      final category = (await repository.getCategories()).singleWhere(
        (item) => item.nameEn == 'Fun',
      );
      final database = await databaseHelper.db;
      await database.insert('accounts', {
        'id': 'category-history-account',
        'name': 'Cash',
        'account_type': 'cash',
        'currency_code': 'IRR',
        'opening_balance_minor': 0,
        'opening_balance_date': '2026-12-01',
        'created_at': '2026-12-01T00:00:00.000Z',
        'updated_at': '2026-12-01T00:00:00.000Z',
      });
      await SqliteTransactionRepository(databaseHelper).create(
        FinancialTransaction(
          id: 'category-history-expense',
          kind: TransactionKind.expense,
          accountId: 'category-history-account',
          categoryId: category.id,
          amountMinor: 125,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
      );

      await repository.archiveCategory(category.id);

      final transaction = (await database.query(
        'transactions',
        where: 'id = ?',
        whereArgs: ['category-history-expense'],
      )).single;
      expect(transaction['category_id'], category.id);
      expect(await repository.getCategoryById(category.id), isNotNull);
      expect(
        (await repository.getCategoryById(category.id))?.isArchived,
        isTrue,
      );
      expect(
        (await SqliteTransactionRepository(
          databaseHelper,
        ).getCategories(TransactionKind.expense)).map((item) => item.id),
        isNot(contains(category.id)),
      );
      await expectLater(
        repository.archiveCategory(category.id),
        throwsA(isA<CategoryUnavailableException>()),
      );
    },
  );

  test(
    'category-name migration leaves localized system duplicates untouched',
    () async {
      final database = await databaseHelper.db;
      final duplicateSystemCategory = {
        CategoryTable.id: 'expense_food_legacy_copy',
        CategoryTable.nameFa: 'خوراک',
        CategoryTable.nameEn: 'Food',
        CategoryTable.type: 'expense',
        CategoryTable.isSystem: 1,
        CategoryTable.isArchived: 0,
        CategoryTable.createdAt: '2026-12-01T00:00:00.000Z',
      };
      await database.insert(CategoryTable.tableName, duplicateSystemCategory);

      final runner = MigrationRunner({
        5: (database, version) async {
          for (final index in CategoryTable.createCustomNameIndexes) {
            await database.execute(index);
          }
        },
      });
      await runner.upgrade(database, fromVersion: 4, toVersion: 5);

      expect(
        (await database.query(
          CategoryTable.tableName,
        )).where((row) => row[CategoryTable.nameEn] == 'Food'),
        hasLength(2),
      );
      final indexes = await database.rawQuery(
        'PRAGMA index_list(${CategoryTable.tableName})',
      );
      expect(
        indexes.map((index) => index['name']),
        containsAll([
          'idx_categories_custom_name_fa',
          'idx_categories_custom_name_en',
        ]),
      );
    },
  );
}
