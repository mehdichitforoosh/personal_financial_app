import 'account_table.dart';
import 'category_table.dart';
import 'currency_table.dart';

class TransactionTable {
  static const tableName = 'transactions';
  static const id = 'id';
  static const transactionType = 'transaction_type';
  static const status = 'status';
  static const occurredAtUtc = 'occurred_at_utc';
  static const localDate = 'local_date';
  static const accountId = 'account_id';
  static const categoryId = 'category_id';
  static const amountMinor = 'amount_minor';
  static const currencyCode = 'currency_code';
  static const payee = 'payee';
  static const note = 'note';
  static const source = 'source';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';
  static const transferId = 'transfer_id';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $transactionType TEXT NOT NULL CHECK ($transactionType IN ('income', 'expense', 'transfer')),
      $status TEXT NOT NULL DEFAULT 'posted' CHECK ($status IN ('draft', 'posted', 'voided')),
      $occurredAtUtc TEXT NOT NULL,
      $localDate TEXT NOT NULL,
      $accountId TEXT,
      $categoryId TEXT,
      $amountMinor INTEGER NOT NULL CHECK ($amountMinor > 0),
      $currencyCode TEXT NOT NULL,
      $payee TEXT,
      $note TEXT,
      $source TEXT NOT NULL DEFAULT 'manual',
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL,
      FOREIGN KEY ($accountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($categoryId) REFERENCES ${CategoryTable.tableName}(${CategoryTable.id}),
      FOREIGN KEY ($currencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createDateIndex =
      'CREATE INDEX idx_transactions_local_date ON $tableName($localDate)';
}
