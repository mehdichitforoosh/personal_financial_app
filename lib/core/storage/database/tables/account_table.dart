import 'currency_table.dart';

class AccountTable {
  static const tableName = 'accounts';
  static const id = 'id';
  static const name = 'name';
  static const accountType = 'account_type';
  static const currencyCode = 'currency_code';
  static const openingBalanceMinor = 'opening_balance_minor';
  static const openingBalanceDate = 'opening_balance_date';
  static const accountNumber = 'account_number';
  static const isArchived = 'is_archived';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $name TEXT NOT NULL CHECK (length(trim($name)) > 0),
      $accountType TEXT NOT NULL,
      $currencyCode TEXT NOT NULL,
      $openingBalanceMinor INTEGER NOT NULL,
      $openingBalanceDate TEXT NOT NULL,
      $isArchived INTEGER NOT NULL DEFAULT 0 CHECK ($isArchived IN (0, 1)),
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL,
      FOREIGN KEY ($currencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createNameIndex =
      'CREATE INDEX idx_accounts_name ON $tableName($name)';
}
