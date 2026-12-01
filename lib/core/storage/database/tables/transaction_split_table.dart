import 'category_table.dart';
import 'transaction_table.dart';

class TransactionSplitTable {
  static const tableName = 'transaction_splits';
  static const id = 'id';
  static const transactionId = 'transaction_id';
  static const categoryId = 'category_id';
  static const amountMinor = 'amount_minor';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $transactionId TEXT NOT NULL,
      $categoryId TEXT NOT NULL,
      $amountMinor INTEGER NOT NULL CHECK ($amountMinor > 0),
      FOREIGN KEY ($transactionId) REFERENCES ${TransactionTable.tableName}(${TransactionTable.id}) ON DELETE CASCADE,
      FOREIGN KEY ($categoryId) REFERENCES ${CategoryTable.tableName}(${CategoryTable.id}),
      UNIQUE ($transactionId, $categoryId)
    )
  ''';

  static const createTransactionIndex =
      'CREATE INDEX idx_transaction_splits_transaction_id '
      'ON $tableName($transactionId)';
}
