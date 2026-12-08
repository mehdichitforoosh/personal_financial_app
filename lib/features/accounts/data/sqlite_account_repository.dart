import 'package:sqflite/sqflite.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/category_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../../../core/storage/database/tables/transaction_table.dart';
import '../../../core/storage/database/tables/transfer_table.dart';
import '../domain/account.dart';
import '../domain/account_history_entry.dart';
import '../domain/account_repository.dart';

class SqliteAccountRepository implements AccountRepository {
  SqliteAccountRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;

  @override
  Future<void> createAccount(Account account) async {
    final database = await _databaseHelper.db;
    await database.insert(AccountTable.tableName, {
      AccountTable.id: account.id,
      AccountTable.name: account.name,
      AccountTable.accountType: account.type.storageValue,
      AccountTable.currencyCode: account.currencyCode,
      AccountTable.openingBalanceMinor: account.openingBalanceMinor,
      AccountTable.openingBalanceDate: account.openingBalanceDate
          .toIso8601String(),
      AccountTable.accountNumber: account.accountNumber,
      AccountTable.createdAt: DateTime.now().toUtc().toIso8601String(),
      AccountTable.updatedAt: DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  @override
  Future<List<Account>> getAccounts() async {
    final database = await _databaseHelper.db;
    final rows = await database.rawQuery('''
      SELECT
        accounts.${AccountTable.id},
        accounts.${AccountTable.name},
        accounts.${AccountTable.accountType},
        accounts.${AccountTable.currencyCode},
        accounts.${AccountTable.openingBalanceMinor},
        accounts.${AccountTable.openingBalanceDate},
        accounts.${AccountTable.accountNumber},
        accounts.${AccountTable.openingBalanceMinor}
          + COALESCE(SUM(ledger.${LedgerEntryTable.amountMinorSigned}), 0)
          AS current_balance_minor
      FROM ${AccountTable.tableName} AS accounts
      LEFT JOIN ${LedgerEntryTable.tableName} AS ledger
        ON ledger.${LedgerEntryTable.accountId} = accounts.${AccountTable.id}
        AND ledger.${LedgerEntryTable.currencyCode} = accounts.${AccountTable.currencyCode}
      WHERE accounts.${AccountTable.isArchived} = 0
      GROUP BY accounts.${AccountTable.id}
      ORDER BY accounts.${AccountTable.name} COLLATE NOCASE
    ''');

    return rows.map(_accountFromRow).toList(growable: false);
  }

  @override
  Future<Account?> getAccountById(String id) async {
    final database = await _databaseHelper.db;
    final rows = await database.rawQuery(
      '''
      SELECT
        accounts.${AccountTable.id},
        accounts.${AccountTable.name},
        accounts.${AccountTable.accountType},
        accounts.${AccountTable.currencyCode},
        accounts.${AccountTable.openingBalanceMinor},
        accounts.${AccountTable.openingBalanceDate},
        accounts.${AccountTable.accountNumber},
        accounts.${AccountTable.isArchived},
        accounts.${AccountTable.openingBalanceMinor}
          + COALESCE((
            SELECT SUM(ledger.${LedgerEntryTable.amountMinorSigned})
            FROM ${LedgerEntryTable.tableName} AS ledger
            WHERE ledger.${LedgerEntryTable.accountId} = accounts.${AccountTable.id}
              AND ledger.${LedgerEntryTable.currencyCode} = accounts.${AccountTable.currencyCode}
          ), 0) AS current_balance_minor
      FROM ${AccountTable.tableName} AS accounts
      WHERE accounts.${AccountTable.id} = ?
      LIMIT 1
      ''',
      [id],
    );
    return rows.isEmpty ? null : _accountFromRow(rows.single);
  }

  @override
  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
    String? accountNumber,
  }) async {
    final database = await _databaseHelper.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final updated = await database.update(
      AccountTable.tableName,
      {
        AccountTable.name: name,
        AccountTable.accountType: type.storageValue,
        AccountTable.accountNumber: accountNumber,
        AccountTable.updatedAt: now,
      },
      where: '${AccountTable.id} = ? AND ${AccountTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (updated != 1) {
      throw StateError('The account does not exist or is archived.');
    }
  }

  @override
  Future<void> archiveAccount(String id) async {
    final database = await _databaseHelper.db;
    final updated = await database.update(
      AccountTable.tableName,
      {
        AccountTable.isArchived: 1,
        AccountTable.updatedAt: DateTime.now().toUtc().toIso8601String(),
      },
      where: '${AccountTable.id} = ? AND ${AccountTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (updated != 1) {
      throw StateError('The account does not exist or is already archived.');
    }
  }

  @override
  Future<List<AccountHistoryEntry>> getAccountHistory(
    String accountId, {
    int limit = 100,
    int offset = 0,
  }) async {
    if (limit < 1 || limit > 500) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Expected a value from 1 to 500.',
      );
    }
    if (offset < 0) {
      throw ArgumentError.value(offset, 'offset', 'Offset cannot be negative.');
    }

    final database = await _databaseHelper.db;
    final rows = await database.rawQuery(
      '''
      SELECT
        transactions.${TransactionTable.id},
        transactions.${TransactionTable.transactionType},
        ledger.${LedgerEntryTable.entryRole},
        ABS(ledger.${LedgerEntryTable.amountMinorSigned}) AS amount_minor,
        ledger.${LedgerEntryTable.currencyCode},
        ledger.${LedgerEntryTable.effectiveAt},
        transactions.${TransactionTable.note},
        categories.${CategoryTable.nameFa} AS category_name_fa,
        categories.${CategoryTable.nameEn} AS category_name_en,
        CASE
          WHEN ledger.${LedgerEntryTable.entryRole} = 'transfer_source'
            THEN destination.${AccountTable.name}
          WHEN ledger.${LedgerEntryTable.entryRole} = 'transfer_destination'
            THEN source.${AccountTable.name}
        END AS other_account_name
      FROM ${LedgerEntryTable.tableName} AS ledger
      JOIN ${TransactionTable.tableName} AS transactions
        ON transactions.${TransactionTable.id} = ledger.${LedgerEntryTable.transactionId}
      LEFT JOIN ${CategoryTable.tableName} AS categories
        ON categories.${CategoryTable.id} = transactions.${TransactionTable.categoryId}
      LEFT JOIN ${TransferTable.tableName} AS transfers
        ON transfers.${TransferTable.id} = transactions.${TransactionTable.transferId}
      LEFT JOIN ${AccountTable.tableName} AS source
        ON source.${AccountTable.id} = transfers.${TransferTable.sourceAccountId}
      LEFT JOIN ${AccountTable.tableName} AS destination
        ON destination.${AccountTable.id} = transfers.${TransferTable.destinationAccountId}
      WHERE ledger.${LedgerEntryTable.accountId} = ?
        AND transactions.${TransactionTable.status} = 'posted'
        AND transactions.${TransactionTable.transactionType}
          IN ('income', 'expense', 'transfer')
      ORDER BY ledger.${LedgerEntryTable.effectiveAt} DESC,
        ledger.${LedgerEntryTable.createdAt} DESC,
        ledger.${LedgerEntryTable.id} DESC
      LIMIT ? OFFSET ?
      ''',
      [accountId, limit, offset],
    );
    return rows.map(_historyEntryFromRow).toList(growable: false);
  }

  Account _accountFromRow(Map<String, Object?> row) {
    return Account(
      id: row[AccountTable.id]! as String,
      name: row[AccountTable.name]! as String,
      type: AccountType.fromStorage(row[AccountTable.accountType]! as String),
      currencyCode: row[AccountTable.currencyCode]! as String,
      openingBalanceMinor: row[AccountTable.openingBalanceMinor]! as int,
      currentBalanceMinor: row['current_balance_minor']! as int,
      openingBalanceDate: DateTime.parse(
        row[AccountTable.openingBalanceDate]! as String,
      ),
      accountNumber: row[AccountTable.accountNumber] as String?,
      isArchived: row[AccountTable.isArchived] == 1,
    );
  }

  AccountHistoryEntry _historyEntryFromRow(Map<String, Object?> row) {
    final type = row[TransactionTable.transactionType] as String;
    final role = row[LedgerEntryTable.entryRole] as String;
    final kind = switch ((type, role)) {
      ('income', _) => AccountHistoryKind.income,
      ('expense', _) => AccountHistoryKind.expense,
      ('transfer', 'transfer_source') => AccountHistoryKind.transferSent,
      ('transfer', 'transfer_destination') =>
        AccountHistoryKind.transferReceived,
      _ => throw StateError('Unsupported account history event: $type/$role'),
    };
    return AccountHistoryEntry(
      id: row[TransactionTable.id]! as String,
      kind: kind,
      amountMinor: row['amount_minor']! as int,
      currencyCode: row[LedgerEntryTable.currencyCode]! as String,
      occurredAt: DateTime.parse(row[LedgerEntryTable.effectiveAt]! as String),
      note: row[TransactionTable.note] as String?,
      categoryNameFa: row['category_name_fa'] as String?,
      categoryNameEn: row['category_name_en'] as String?,
      otherAccountName: row['other_account_name'] as String?,
    );
  }
}
