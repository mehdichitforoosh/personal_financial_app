import 'package:sqflite/sqflite.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../domain/account.dart';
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
    );
  }
}
