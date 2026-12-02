import 'account_table.dart';
import 'currency_table.dart';

class TransferTable {
  static const tableName = 'transfers';
  static const id = 'id';
  static const sourceAccountId = 'source_account_id';
  static const destinationAccountId = 'destination_account_id';
  static const sourceAmountMinor = 'source_amount_minor';
  static const sourceCurrencyCode = 'source_currency_code';
  static const destinationAmountMinor = 'destination_amount_minor';
  static const destinationCurrencyCode = 'destination_currency_code';
  static const exchangeRateNumerator = 'exchange_rate_numerator';
  static const exchangeRateDenominator = 'exchange_rate_denominator';
  static const occurredAtUtc = 'occurred_at_utc';
  static const note = 'note';
  static const createdAt = 'created_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $sourceAccountId TEXT NOT NULL,
      $destinationAccountId TEXT NOT NULL,
      $sourceAmountMinor INTEGER NOT NULL CHECK ($sourceAmountMinor > 0),
      $sourceCurrencyCode TEXT NOT NULL,
      $destinationAmountMinor INTEGER NOT NULL CHECK ($destinationAmountMinor > 0),
      $destinationCurrencyCode TEXT NOT NULL,
      $occurredAtUtc TEXT NOT NULL,
      $note TEXT,
      $createdAt TEXT NOT NULL,
      CHECK ($sourceAccountId != $destinationAccountId),
      CHECK ($sourceCurrencyCode = $destinationCurrencyCode),
      CHECK ($sourceAmountMinor = $destinationAmountMinor),
      FOREIGN KEY ($sourceAccountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($destinationAccountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($sourceCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code}),
      FOREIGN KEY ($destinationCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createCrossCurrencyTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $sourceAccountId TEXT NOT NULL,
      $destinationAccountId TEXT NOT NULL,
      $sourceAmountMinor INTEGER NOT NULL CHECK ($sourceAmountMinor > 0),
      $sourceCurrencyCode TEXT NOT NULL,
      $destinationAmountMinor INTEGER NOT NULL CHECK ($destinationAmountMinor > 0),
      $destinationCurrencyCode TEXT NOT NULL,
      $exchangeRateNumerator TEXT,
      $exchangeRateDenominator TEXT,
      $occurredAtUtc TEXT NOT NULL,
      $note TEXT,
      $createdAt TEXT NOT NULL,
      CHECK ($sourceAccountId != $destinationAccountId),
      CHECK (
        ($sourceCurrencyCode = $destinationCurrencyCode
          AND $sourceAmountMinor = $destinationAmountMinor
          AND $exchangeRateNumerator IS NULL
          AND $exchangeRateDenominator IS NULL)
        OR
        ($sourceCurrencyCode != $destinationCurrencyCode
          AND length($exchangeRateNumerator) > 0
          AND length($exchangeRateDenominator) > 0)
      ),
      FOREIGN KEY ($sourceAccountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($destinationAccountId) REFERENCES ${AccountTable.tableName}(${AccountTable.id}),
      FOREIGN KEY ($sourceCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code}),
      FOREIGN KEY ($destinationCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';
}
