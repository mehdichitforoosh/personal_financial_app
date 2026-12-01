import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/budget_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_split_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/features/budgets/data/sqlite_budget_repository.dart';
import 'package:personal_financial_app/features/budgets/domain/create_budget.dart';
import 'package:personal_financial_app/features/budgets/domain/monthly_budget.dart';
import 'package:personal_financial_app/features/budgets/domain/update_budget.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteBudgetRepository repository;

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    repository = SqliteBudgetRepository(databaseHelper);
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  test('creates overall-only, category-only, and combined budgets', () async {
    final totalOnly = await repository.createBudget(
      _draft(month: DateTime(2026, 12), total: 1000),
    );
    final categoriesOnly = await repository.createBudget(
      _draft(
        month: DateTime(2026, 11),
        categories: const [
          BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 400),
        ],
      ),
    );
    final combined = await repository.createBudget(
      _draft(
        month: DateTime(2026, 10),
        total: 2000,
        categories: const [
          BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 5000),
        ],
      ),
    );

    expect(await repository.getBudget(totalOnly), isNotNull);
    expect(
      (await repository.getBudget(categoriesOnly))!.totalLimitMinor,
      isNull,
    );
    expect(
      (await repository.getBudget(combined))!.categoryActuals,
      hasLength(1),
    );
    expect(
      (await repository.getBudget(combined))!.categoryActuals.single.limitMinor,
      5000,
    );
  });

  test(
    'current budget query returns active current-month summaries only',
    () async {
      final activeId = await repository.createBudget(
        _draft(month: DateTime(2027, 1), total: 100),
      );
      final archivedId = await repository.createBudget(
        _draft(month: DateTime(2027, 1), total: 200),
      );
      await repository.archiveBudget(archivedId);
      await repository.createBudget(
        _draft(month: DateTime(2026, 12), total: 300),
      );
      await _insertExpense(
        date: '2027-01-01',
        amount: 40,
        id: 'current-month-actual',
      );

      final current = await repository.getCurrentBudgets(
        now: DateTime(2027, 1, 15),
      );
      expect(current, hasLength(1));
      expect(current.single.id, activeId);
      expect(current.single.totalActualMinor, 40);
      expect(current.single.isArchived, isFalse);
    },
  );

  test(
    'updates month, currency, overall cap, and category allocations atomically',
    () async {
      final id = await repository.createBudget(
        _draft(
          month: DateTime(2026, 12),
          total: 1000,
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 300),
          ],
        ),
      );
      await UpdateBudget(repository)(
        id,
        _draft(
          month: DateTime(2027, 1, 25),
          currency: 'USD',
          categories: const [
            BudgetCategoryLimit(
              categoryId: 'expense_transport',
              limitMinor: 500,
            ),
          ],
        ),
      );
      final updated = (await repository.getBudget(id))!;
      expect(updated.month, DateTime(2027, 1));
      expect(updated.currencyCode, 'USD');
      expect(updated.totalLimitMinor, isNull);
      expect(updated.categoryActuals.single.categoryId, 'expense_transport');
    },
  );

  test('archives softly and keeps the budget and its caps visible', () async {
    final id = await repository.createBudget(
      _draft(
        month: DateTime(2026, 12),
        total: 1000,
        categories: const [
          BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 200),
        ],
      ),
    );
    await repository.archiveBudget(id);

    final result = (await repository.getBudgets()).single;
    expect(result.id, id);
    expect(result.isArchived, isTrue);
    expect(result.totalLimitMinor, 1000);
    expect(result.categoryActuals.single.limitMinor, 200);
    await expectLater(repository.archiveBudget(id), throwsStateError);
    await expectLater(
      repository.updateBudget(id, _draft(month: DateTime(2026, 12), total: 2)),
      throwsStateError,
    );
  });

  test(
    'rejects missing, zero, duplicate, and int64-overflowing limits',
    () async {
      final create = CreateBudget(repository);
      final cases = [
        _draft(month: DateTime(2026, 12)),
        _draft(month: DateTime(2026, 12), total: 0),
        _draft(
          month: DateTime(2026, 12),
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 1),
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 2),
          ],
        ),
      ];
      for (final draft in cases) {
        await expectLater(create(draft), throwsArgumentError);
      }
      await expectLater(
        create(_draft(month: DateTime(2026, 12), total: -1)),
        throwsArgumentError,
      );
      await expectLater(
        repository.createBudget(
          _draft(
            month: DateTime(2026, 12),
            total: 1,
            categories: const [
              BudgetCategoryLimit(
                categoryId: 'expense_food',
                limitMinor: 9223372036854775807,
              ),
            ],
          ),
        ),
        completes,
      );
      await expectLater(
        repository.createBudget(
          _draft(
            month: DateTime(2026, 12),
            categories: const [
              BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 0),
            ],
          ),
        ),
        throwsArgumentError,
      );
    },
  );

  test('rejects income, missing, and archived category assignments', () async {
    final database = await databaseHelper.db;
    await expectLater(
      repository.createBudget(
        _draft(month: DateTime(2026, 12), total: 100, currency: 'UNKNOWN'),
      ),
      throwsStateError,
    );
    for (final categoryId in ['income_salary', 'missing_category']) {
      await expectLater(
        repository.createBudget(
          _draft(
            month: DateTime(2026, 12),
            categories: [
              BudgetCategoryLimit(categoryId: categoryId, limitMinor: 10),
            ],
          ),
        ),
        throwsStateError,
      );
    }
    await database.update(
      'categories',
      {'is_archived': 1},
      where: 'id = ?',
      whereArgs: ['expense_food'],
    );
    await expectLater(
      repository.createBudget(
        _draft(
          month: DateTime(2026, 12),
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 10),
          ],
        ),
      ),
      throwsStateError,
    );
    expect(await database.query(BudgetTable.tableName), isEmpty);
  });

  test(
    'actuals include matching posted expenses and split allocations once',
    () async {
      await repository.createBudget(
        _draft(
          month: DateTime(2024, 1),
          total: 2000,
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 600),
          ],
        ),
      );
      await _insertExpense(
        date: '2023-12-31',
        amount: 40,
        categoryId: 'expense_food',
        id: 'outside-before',
      );
      await _insertExpense(
        date: '2024-01-01',
        amount: 200,
        categoryId: 'expense_food',
        id: 'first-day',
      );
      await _insertExpense(
        date: '2024-01-31',
        amount: 500,
        id: 'split-last-day',
        splits: const [
          BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 300),
          BudgetCategoryLimit(categoryId: 'expense_transport', limitMinor: 200),
        ],
      );
      await _insertExpense(
        date: '2024-02-01',
        amount: 100,
        categoryId: 'expense_food',
        id: 'outside-after',
      );
      await _insertExpense(
        date: '2024-01-12',
        amount: 900,
        categoryId: 'expense_food',
        currency: 'USD',
        id: 'other-currency',
      );
      await _insertExpense(
        date: '2024-01-13',
        amount: 300,
        categoryId: 'income_salary',
        type: 'income',
        id: 'income',
      );
      await _insertExpense(
        date: '2024-01-14',
        amount: 700,
        type: 'transfer',
        id: 'transfer',
      );
      await _insertExpense(
        date: '2024-01-15',
        amount: 123,
        categoryId: 'expense_food',
        status: 'draft',
        id: 'draft-expense',
      );
      await _insertExpense(
        date: '2024-01-16',
        amount: 124,
        categoryId: 'expense_food',
        status: 'voided',
        id: 'voided-expense',
      );

      final budget = (await repository.getBudgets()).single;
      expect(budget.totalActualMinor, 700);
      final actuals = {
        for (final category in budget.categoryActuals)
          category.categoryId: category,
      };
      expect(actuals['expense_food']!.actualMinor, 500);
      expect(actuals['expense_food']!.limitMinor, 600);
      expect(actuals['expense_transport']!.actualMinor, 200);
      expect(actuals['expense_transport']!.limitMinor, isNull);
      expect(
        actuals.values.fold<int>(
          0,
          (sum, category) => sum + category.actualMinor,
        ),
        budget.totalActualMinor,
      );
    },
  );

  test(
    'includes leap day and handles the December to January boundary',
    () async {
      final januaryId = await repository.createBudget(
        _draft(month: DateTime(2024, 1), total: 100),
      );
      await repository.createBudget(
        _draft(
          month: DateTime(2024, 2),
          total: 100,
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 1),
          ],
        ),
      );
      await _insertExpense(
        date: '2023-12-31',
        amount: 3,
        categoryId: 'expense_food',
        id: 'december',
      );
      await _insertExpense(
        date: '2024-01-01',
        amount: 5,
        categoryId: 'expense_food',
        id: 'january',
      );
      await _insertExpense(
        date: '2024-02-29',
        amount: 7,
        categoryId: 'expense_food',
        id: 'leap-day',
      );
      await _insertExpense(
        date: '2024-03-01',
        amount: 11,
        categoryId: 'expense_food',
        id: 'march',
      );

      expect((await repository.getBudget(januaryId))!.totalActualMinor, 5);
      final february = (await repository.getBudgets()).firstWhere(
        (budget) => budget.month == DateTime(2024, 2),
      );
      expect(february.totalActualMinor, 7);
      expect(february.categoryActuals.single.actualMinor, 7);
    },
  );

  test(
    'rolls back budget and allocations when allocation insert fails',
    () async {
      final database = await databaseHelper.db;
      await database.execute('''
      CREATE TRIGGER reject_test_budget_category
      BEFORE INSERT ON ${BudgetCategoryTable.tableName}
      BEGIN
        SELECT RAISE(ABORT, 'test allocation failure');
      END
    ''');
      await expectLater(
        repository.createBudget(
          _draft(
            month: DateTime(2026, 12),
            total: 100,
            categories: const [
              BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 10),
            ],
          ),
        ),
        throwsA(anything),
      );
      expect(await database.query(BudgetTable.tableName), isEmpty);
      expect(await database.query(BudgetCategoryTable.tableName), isEmpty);
    },
  );

  test(
    'rolls back updated plan and old allocations when replacement fails',
    () async {
      final id = await repository.createBudget(
        _draft(
          month: DateTime(2026, 12),
          total: 100,
          categories: const [
            BudgetCategoryLimit(categoryId: 'expense_food', limitMinor: 10),
          ],
        ),
      );
      final database = await databaseHelper.db;
      await database.execute('''
      CREATE TRIGGER reject_test_budget_category
      BEFORE INSERT ON ${BudgetCategoryTable.tableName}
      BEGIN
        SELECT RAISE(ABORT, 'test allocation failure');
      END
    ''');
      await expectLater(
        repository.updateBudget(
          id,
          _draft(
            month: DateTime(2027, 1),
            total: 200,
            categories: const [
              BudgetCategoryLimit(
                categoryId: 'expense_transport',
                limitMinor: 20,
              ),
            ],
          ),
        ),
        throwsA(anything),
      );
      final unchanged = (await repository.getBudget(id))!;
      expect(unchanged.month, DateTime(2026, 12));
      expect(unchanged.totalLimitMinor, 100);
      expect(unchanged.categoryActuals.single.categoryId, 'expense_food');
      expect(unchanged.categoryActuals.single.limitMinor, 10);
    },
  );
}

MonthlyBudgetDraft _draft({
  required DateTime month,
  int? total,
  String currency = 'IRR',
  List<BudgetCategoryLimit> categories = const [],
}) => MonthlyBudgetDraft(
  month: month,
  currencyCode: currency,
  totalLimitMinor: total,
  categoryLimits: categories,
);

Future<void> _insertExpense({
  required String date,
  required int amount,
  required String id,
  String? categoryId,
  String currency = 'IRR',
  String type = 'expense',
  String status = 'posted',
  List<BudgetCategoryLimit> splits = const [],
}) async {
  final database = await DatabaseHelper.instance.db;
  await database.insert(TransactionTable.tableName, {
    TransactionTable.id: id,
    TransactionTable.transactionType: type,
    TransactionTable.status: status,
    TransactionTable.occurredAtUtc: '${date}T12:00:00.000Z',
    TransactionTable.localDate: date,
    TransactionTable.accountId: null,
    TransactionTable.categoryId: categoryId,
    TransactionTable.amountMinor: amount,
    TransactionTable.currencyCode: currency,
    TransactionTable.source: 'manual',
    TransactionTable.createdAt: '${date}T12:00:00.000Z',
    TransactionTable.updatedAt: '${date}T12:00:00.000Z',
  });
  for (var index = 0; index < splits.length; index++) {
    final split = splits[index];
    await database.insert(TransactionSplitTable.tableName, {
      TransactionSplitTable.id: '$id-split-$index',
      TransactionSplitTable.transactionId: id,
      TransactionSplitTable.categoryId: split.categoryId,
      TransactionSplitTable.amountMinor: split.limitMinor,
    });
  }
}
