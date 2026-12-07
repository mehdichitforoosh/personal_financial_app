import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/money/currency_precision.dart';
import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/budget_table.dart';
import '../../../core/storage/database/tables/category_table.dart';
import '../../../core/storage/database/tables/currency_table.dart';
import '../../../core/storage/database/tables/transaction_split_table.dart';
import '../../../core/storage/database/tables/transaction_table.dart';
import '../domain/budget_repository.dart';
import '../domain/monthly_budget.dart';
import '../domain/validate_budget.dart';

class SqliteBudgetRepository implements BudgetRepository {
  SqliteBudgetRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;
  static const Uuid _uuid = Uuid();

  @override
  Future<List<MonthlyBudget>> getBudgets() async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      BudgetTable.tableName,
      orderBy: '${BudgetTable.startDate} DESC, ${BudgetTable.createdAt} DESC',
    );
    final budgets = <MonthlyBudget>[];
    for (final row in rows) {
      budgets.add(await _loadBudget(database, row));
    }
    return budgets;
  }

  @override
  Future<List<MonthlyBudget>> getCurrentBudgets({required DateTime now}) async {
    final database = await _databaseHelper.db;
    final startDate =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-01';
    final rows = await database.query(
      BudgetTable.tableName,
      where: '${BudgetTable.startDate} = ? AND ${BudgetTable.isArchived} = 0',
      whereArgs: [startDate],
      orderBy: '${BudgetTable.createdAt} DESC',
    );
    final budgets = <MonthlyBudget>[];
    for (final row in rows) {
      budgets.add(await _loadBudget(database, row));
    }
    return budgets;
  }

  @override
  Future<MonthlyBudget?> getBudget(String id) async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      BudgetTable.tableName,
      where: '${BudgetTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _loadBudget(database, rows.single);
  }

  @override
  Future<List<String>> getActiveCurrencies() async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      CurrencyTable.tableName,
      columns: [CurrencyTable.code],
      where: '${CurrencyTable.isActive} = 1',
      orderBy:
          "CASE ${CurrencyTable.code} WHEN 'IRR' THEN 0 "
          "WHEN 'USD' THEN 1 WHEN 'EUR' THEN 2 ELSE 3 END, "
          '${CurrencyTable.code}',
    );
    return rows
        .map((row) => row[CurrencyTable.code]! as String)
        .where((code) => supportedCurrencyCodes.contains(code))
        .toList();
  }

  @override
  Future<List<BudgetCategoryChoice>> getActiveExpenseCategories() async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      CategoryTable.tableName,
      columns: [CategoryTable.id, CategoryTable.nameFa, CategoryTable.nameEn],
      where: '${CategoryTable.type} = ? AND ${CategoryTable.isArchived} = 0',
      whereArgs: ['expense'],
      orderBy: '${CategoryTable.nameEn} COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => BudgetCategoryChoice(
            id: row[CategoryTable.id]! as String,
            nameFa: row[CategoryTable.nameFa]! as String,
            nameEn: row[CategoryTable.nameEn]! as String,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<String> createBudget(MonthlyBudgetDraft draft) async {
    validateBudgetDraft(draft);
    final database = await _databaseHelper.db;
    final id = _uuid.v4();
    final timestamp = DateTime.now().toUtc().toIso8601String();
    await database.transaction((txn) async {
      await _validateReferences(txn, draft);
      await txn.insert(BudgetTable.tableName, {
        BudgetTable.id: id,
        BudgetTable.startDate: draft.startDate,
        BudgetTable.currencyCode: draft.currencyCode,
        BudgetTable.totalLimitMinor: draft.totalLimitMinor,
        BudgetTable.isArchived: 0,
        BudgetTable.createdAt: timestamp,
        BudgetTable.updatedAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      await _insertLimits(txn, id, draft.categoryLimits);
    });
    return id;
  }

  @override
  Future<void> updateBudget(String id, MonthlyBudgetDraft draft) async {
    validateBudgetDraft(draft);
    final database = await _databaseHelper.db;
    await database.transaction((txn) async {
      await _validateReferences(txn, draft);
      final updated = await txn.update(
        BudgetTable.tableName,
        {
          BudgetTable.startDate: draft.startDate,
          BudgetTable.currencyCode: draft.currencyCode,
          BudgetTable.totalLimitMinor: draft.totalLimitMinor,
          BudgetTable.updatedAt: DateTime.now().toUtc().toIso8601String(),
        },
        where: '${BudgetTable.id} = ? AND ${BudgetTable.isArchived} = 0',
        whereArgs: [id],
      );
      if (updated != 1) {
        throw StateError('Budget does not exist or is archived.');
      }
      await txn.delete(
        BudgetCategoryTable.tableName,
        where: '${BudgetCategoryTable.budgetId} = ?',
        whereArgs: [id],
      );
      await _insertLimits(txn, id, draft.categoryLimits);
    });
  }

  @override
  Future<void> archiveBudget(String id) async {
    final database = await _databaseHelper.db;
    final updated = await database.update(
      BudgetTable.tableName,
      {BudgetTable.isArchived: 1},
      where: '${BudgetTable.id} = ? AND ${BudgetTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (updated != 1) throw StateError('Budget does not exist or is archived.');
  }

  Future<void> _validateReferences(
    DatabaseExecutor database,
    MonthlyBudgetDraft draft,
  ) async {
    final currencies = await database.query(
      CurrencyTable.tableName,
      columns: [CurrencyTable.code],
      where: '${CurrencyTable.code} = ? AND ${CurrencyTable.isActive} = 1',
      whereArgs: [draft.currencyCode],
      limit: 1,
    );
    if (currencies.isEmpty) throw StateError('Budget currency is unavailable.');

    final ids = draft.categoryLimits.map((limit) => limit.categoryId).toSet();
    if (ids.length != draft.categoryLimits.length) {
      throw ArgumentError('Category assignments must be unique.');
    }
    if (ids.isEmpty) return;
    final placeholders = List.filled(ids.length, '?').join(', ');
    final categories = await database.query(
      CategoryTable.tableName,
      columns: [CategoryTable.id],
      where:
          '${CategoryTable.id} IN ($placeholders) '
          'AND ${CategoryTable.type} = ? AND ${CategoryTable.isArchived} = 0',
      whereArgs: [...ids, 'expense'],
    );
    if (categories.length != ids.length) {
      throw StateError(
        'Every budget category must be an active expense category.',
      );
    }
  }

  Future<void> _insertLimits(
    DatabaseExecutor database,
    String budgetId,
    List<BudgetCategoryLimit> limits,
  ) async {
    for (final limit in limits) {
      await database.insert(BudgetCategoryTable.tableName, {
        BudgetCategoryTable.id: _uuid.v4(),
        BudgetCategoryTable.budgetId: budgetId,
        BudgetCategoryTable.categoryId: limit.categoryId,
        BudgetCategoryTable.limitMinor: limit.limitMinor,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    }
  }

  Future<MonthlyBudget> _loadBudget(
    DatabaseExecutor database,
    Map<String, Object?> row,
  ) async {
    final id = row[BudgetTable.id]! as String;
    final startDate = row[BudgetTable.startDate]! as String;
    final nextMonth = _nextMonth(startDate);
    final currency = row[BudgetTable.currencyCode]! as String;
    final limitRows = await database.rawQuery(
      '''
      SELECT
        categories.${CategoryTable.id} AS category_id,
        categories.${CategoryTable.nameFa} AS name_fa,
        categories.${CategoryTable.nameEn} AS name_en,
        budget_categories.${BudgetCategoryTable.limitMinor} AS limit_minor,
        COALESCE(actuals.actual_minor, 0) AS actual_minor
      FROM ${CategoryTable.tableName} AS categories
      LEFT JOIN ${BudgetCategoryTable.tableName} AS budget_categories
        ON budget_categories.${BudgetCategoryTable.categoryId} = categories.${CategoryTable.id}
        AND budget_categories.${BudgetCategoryTable.budgetId} = ?
      LEFT JOIN (
        SELECT category_id, SUM(amount_minor) AS actual_minor
        FROM (
          SELECT transactions.${TransactionTable.categoryId} AS category_id,
                 transactions.${TransactionTable.amountMinor} AS amount_minor
          FROM ${TransactionTable.tableName} AS transactions
          WHERE transactions.${TransactionTable.transactionType} = 'expense'
            AND transactions.${TransactionTable.status} = 'posted'
            AND transactions.${TransactionTable.categoryId} IS NOT NULL
            AND transactions.${TransactionTable.currencyCode} = ?
            AND transactions.${TransactionTable.localDate} >= ?
            AND transactions.${TransactionTable.localDate} < ?
            AND NOT EXISTS (
              SELECT 1 FROM ${TransactionSplitTable.tableName} AS splits
              WHERE splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
            )
          UNION ALL
          SELECT splits.${TransactionSplitTable.categoryId} AS category_id,
                 splits.${TransactionSplitTable.amountMinor} AS amount_minor
          FROM ${TransactionSplitTable.tableName} AS splits
          JOIN ${TransactionTable.tableName} AS transactions
            ON transactions.${TransactionTable.id} = splits.${TransactionSplitTable.transactionId}
          WHERE transactions.${TransactionTable.transactionType} = 'expense'
            AND transactions.${TransactionTable.status} = 'posted'
            AND transactions.${TransactionTable.currencyCode} = ?
            AND transactions.${TransactionTable.localDate} >= ?
            AND transactions.${TransactionTable.localDate} < ?
        )
        GROUP BY category_id
      ) AS actuals ON actuals.category_id = categories.${CategoryTable.id}
      WHERE categories.${CategoryTable.type} = 'expense'
        AND (actuals.category_id IS NOT NULL OR budget_categories.${BudgetCategoryTable.id} IS NOT NULL)
      ORDER BY categories.${CategoryTable.nameEn} COLLATE NOCASE
      ''',
      [id, currency, startDate, nextMonth, currency, startDate, nextMonth],
    );
    final totalRows = await database.rawQuery(
      '''
      SELECT COALESCE(SUM(${TransactionTable.amountMinor}), 0) AS total_actual
      FROM ${TransactionTable.tableName}
      WHERE ${TransactionTable.transactionType} = 'expense'
        AND ${TransactionTable.status} = 'posted'
        AND ${TransactionTable.currencyCode} = ?
        AND ${TransactionTable.localDate} >= ?
        AND ${TransactionTable.localDate} < ?
      ''',
      [currency, startDate, nextMonth],
    );
    return MonthlyBudget(
      id: id,
      month: DateTime.parse(startDate),
      currencyCode: currency,
      totalLimitMinor: row[BudgetTable.totalLimitMinor] as int?,
      isArchived: row[BudgetTable.isArchived] == 1,
      totalActualMinor: totalRows.single['total_actual']! as int,
      categoryActuals: limitRows
          .map(
            (entry) => BudgetCategoryActual(
              categoryId: entry['category_id']! as String,
              nameFa: entry['name_fa']! as String,
              nameEn: entry['name_en']! as String,
              actualMinor: entry['actual_minor']! as int,
              limitMinor: entry['limit_minor'] as int?,
            ),
          )
          .toList(growable: false),
    );
  }

  String _nextMonth(String startDate) {
    final start = DateTime.parse(startDate);
    final next = DateTime(start.year, start.month + 1);
    return '${next.year.toString().padLeft(4, '0')}-'
        '${next.month.toString().padLeft(2, '0')}-01';
  }
}
