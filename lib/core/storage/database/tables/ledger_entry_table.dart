import 'account_table.dart';
import 'currency_table.dart';
import 'transaction_table.dart';

class LedgerEntryTable {
  static const tableName = 'ledger_entries';
  static const id = 'id';
  static const transactionId = 'transaction_id';
  static const accountId = 'account_id';
  static const entryRole = 'entry_role';
  static const amountMinorSigned = 'amount_minor_signed';
  static const currencyCode = 'currency_code';
  static const effectiveAt = 'effective_at';
  static const createdAt = 'created_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $transactionId TEXT NOT NULL,
      $accountId TEXT NOT NULL,
      $entryRole TEXT NOT NULL,
      $amountMinorSigned INTEGER NOT NULL CHECK ($amountMinorSigned != 0),
      $currencyCode TEXT NOT NULL,
      $effectiveAt TEXT NOT NULL,
      $createdAt TEXT NOT NULL,
      FOREIGN KEY ($transactionId) REFERENCES ${TransactionTable.tableName}(${TransactionTable.id}),
      FOREIGN KEY ($accountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($currencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createAccountDateIndex =
      'CREATE INDEX idx_ledger_account_date ON $tableName($accountId, $effectiveAt)';
}
