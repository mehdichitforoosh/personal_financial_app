import 'category_table.dart';
import 'currency_table.dart';

class BudgetTable {
  static const tableName = 'budgets';
  static const id = 'id';
  static const startDate = 'start_date';
  static const currencyCode = 'currency_code';
  static const totalLimitMinor = 'total_limit_minor';
  static const isArchived = 'is_archived';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $startDate TEXT NOT NULL CHECK (
        length($startDate) = 10
        AND date($startDate) = $startDate
        AND substr($startDate, 9, 2) = '01'
      ),
      $currencyCode TEXT NOT NULL,
      $totalLimitMinor INTEGER CHECK (
        $totalLimitMinor IS NULL OR $totalLimitMinor > 0
      ),
      $isArchived INTEGER NOT NULL DEFAULT 0 CHECK ($isArchived IN (0, 1)),
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL,
      FOREIGN KEY ($currencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createMonthIndex =
      'CREATE INDEX idx_budgets_start_date ON $tableName($startDate DESC)';
  static const createActiveIndex =
      'CREATE INDEX idx_budgets_active ON $tableName($isArchived, $startDate DESC)';
}

class BudgetCategoryTable {
  static const tableName = 'budget_categories';
  static const id = 'id';
  static const budgetId = 'budget_id';
  static const categoryId = 'category_id';
  static const limitMinor = 'limit_minor';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $budgetId TEXT NOT NULL,
      $categoryId TEXT NOT NULL,
      $limitMinor INTEGER NOT NULL CHECK ($limitMinor > 0),
      FOREIGN KEY ($budgetId) REFERENCES ${BudgetTable.tableName}(${BudgetTable.id}) ON DELETE CASCADE,
      FOREIGN KEY ($categoryId) REFERENCES ${CategoryTable.tableName}(${CategoryTable.id}),
      UNIQUE ($budgetId, $categoryId)
    )
  ''';

  static const createBudgetIndex =
      'CREATE INDEX idx_budget_categories_budget_id ON $tableName($budgetId)';
  static const createCategoryIndex =
      'CREATE INDEX idx_budget_categories_category_id ON $tableName($categoryId)';
}
