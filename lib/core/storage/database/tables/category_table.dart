class CategoryTable {
  static const tableName = 'categories';
  static const id = 'id';
  static const nameFa = 'name_fa';
  static const nameEn = 'name_en';
  static const type = 'type';
  static const isSystem = 'is_system';
  static const isArchived = 'is_archived';
  static const createdAt = 'created_at';

  static const createCustomNameIndexes = [
    '''
    CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_custom_name_fa
    ON $tableName($type, lower(trim($nameFa)))
    WHERE $isSystem = 0 AND $isArchived = 0
    ''',
    '''
    CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_custom_name_en
    ON $tableName($type, lower(trim($nameEn)))
    WHERE $isSystem = 0 AND $isArchived = 0
    ''',
  ];

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $nameFa TEXT NOT NULL,
      $nameEn TEXT NOT NULL,
      $type TEXT NOT NULL CHECK ($type IN ('income', 'expense')),
      $isSystem INTEGER NOT NULL DEFAULT 1 CHECK ($isSystem IN (0, 1)),
      $isArchived INTEGER NOT NULL DEFAULT 0 CHECK ($isArchived IN (0, 1)),
      $createdAt TEXT NOT NULL
    )
  ''';

  static const seedCategories = [
    {
      id: 'expense_food',
      nameFa: 'خوراک',
      nameEn: 'Food',
      type: 'expense',
      isSystem: 1,
      isArchived: 0,
    },
    {
      id: 'expense_transport',
      nameFa: 'حمل‌ونقل',
      nameEn: 'Transport',
      type: 'expense',
      isSystem: 1,
      isArchived: 0,
    },
    {
      id: 'income_salary',
      nameFa: 'حقوق',
      nameEn: 'Salary',
      type: 'income',
      isSystem: 1,
      isArchived: 0,
    },
  ];
}
