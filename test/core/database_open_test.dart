import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/account_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/budget_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/portfolio_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transfer_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/settings/data/sqlite_settings_repository.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';

void main() {
  test(
    'upgrades populated v7 transfers and preserves transaction links',
    () async {
      sqfliteFfiInit();
      final database = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          singleInstance: false,
          onConfigure: (database) async {
            await database.execute('PRAGMA foreign_keys = ON');
          },
        ),
      );
      try {
        final migrations = DatabaseHelper.migrationRunnerForTesting;
        await migrations.create(database, version: 7);
        final now = DateTime.utc(2026, 12, 1).toIso8601String();
        for (final id in ['source', 'destination']) {
          await database.insert(AccountTable.tableName, {
            AccountTable.id: id,
            AccountTable.name: id,
            AccountTable.accountType: 'cash',
            AccountTable.currencyCode: 'IRR',
            AccountTable.openingBalanceMinor: 0,
            AccountTable.openingBalanceDate: '2026-12-01',
            AccountTable.createdAt: now,
            AccountTable.updatedAt: now,
          });
        }
        await database.insert(TransferTable.tableName, {
          TransferTable.id: 'legacy-transfer',
          TransferTable.sourceAccountId: 'source',
          TransferTable.destinationAccountId: 'destination',
          TransferTable.sourceAmountMinor: 1200,
          TransferTable.sourceCurrencyCode: 'IRR',
          TransferTable.destinationAmountMinor: 1200,
          TransferTable.destinationCurrencyCode: 'IRR',
          TransferTable.occurredAtUtc: now,
          TransferTable.createdAt: now,
        });
        await database.insert(TransactionTable.tableName, {
          TransactionTable.id: 'legacy-transfer-event',
          TransactionTable.transactionType: 'transfer',
          TransactionTable.status: 'posted',
          TransactionTable.occurredAtUtc: now,
          TransactionTable.localDate: '2026-12-01',
          TransactionTable.accountId: 'source',
          TransactionTable.amountMinor: 1200,
          TransactionTable.currencyCode: 'IRR',
          TransactionTable.source: 'manual',
          TransactionTable.createdAt: now,
          TransactionTable.updatedAt: now,
          TransactionTable.transferId: 'legacy-transfer',
        });

        await migrations.upgrade(
          database,
          fromVersion: 7,
          toVersion: DatabaseHelper.schemaVersion,
        );

        final transfer = (await database.query(
          TransferTable.tableName,
          where: '${TransferTable.id} = ?',
          whereArgs: ['legacy-transfer'],
        )).single;
        final transaction = (await database.query(
          TransactionTable.tableName,
          where: '${TransactionTable.id} = ?',
          whereArgs: ['legacy-transfer-event'],
        )).single;
        expect(transfer[TransferTable.sourceAmountMinor], 1200);
        expect(transfer[TransferTable.destinationAmountMinor], 1200);
        expect(transaction[TransactionTable.transferId], 'legacy-transfer');
        expect(await database.rawQuery('PRAGMA foreign_key_check'), isEmpty);
        final columns = await database.rawQuery(
          'PRAGMA table_info(${TransferTable.tableName})',
        );
        expect(
          columns.map((column) => column['name']),
          containsAll([
            TransferTable.exchangeRateNumerator,
            TransferTable.exchangeRateDenominator,
          ]),
        );
      } finally {
        await database.close();
      }
    },
  );

  test('opens the persistent SQLite database', () async {
    final databases = await Future.wait([
      DatabaseHelper.instance.db.timeout(const Duration(seconds: 5)),
      DatabaseHelper.instance.db.timeout(const Duration(seconds: 5)),
      DatabaseHelper.instance.db.timeout(const Duration(seconds: 5)),
    ]);
    expect(databases.every((database) => database.isOpen), isTrue);
    expect(identical(databases[0], databases[1]), isTrue);
    expect(identical(databases[1], databases[2]), isTrue);
    await databases.first.query('accounts');
    await databases.first.query('transactions');
    await databases.first.query('transaction_splits');
    await databases.first.query(BudgetTable.tableName);
    await databases.first.query(BudgetCategoryTable.tableName);
    await databases.first.query(AssetTable.tableName);
    await databases.first.query(HoldingTable.tableName);
    await databases.first.query(AssetValuationTable.tableName);
    final version = await databases.first.rawQuery('PRAGMA user_version');
    expect(version.single['user_version'], 10);
    final accountColumns = await databases.first.rawQuery(
      'PRAGMA table_info(accounts)',
    );
    expect(
      accountColumns.map((column) => column['name']),
      contains(AccountTable.accountNumber),
    );
    final categoryIndexes = await databases.first.rawQuery(
      'PRAGMA index_list(categories)',
    );
    expect(
      categoryIndexes.map((index) => index['name']),
      containsAll([
        'idx_categories_custom_name_fa',
        'idx_categories_custom_name_en',
      ]),
    );
    expect(await databases.first.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    expect(
      await databases.first.rawQuery(
        'PRAGMA foreign_key_list(transaction_splits)',
      ),
      hasLength(2),
    );
    expect(
      await databases.first.rawQuery(
        'PRAGMA foreign_key_list(${BudgetCategoryTable.tableName})',
      ),
      hasLength(2),
    );
    expect(
      await databases.first.rawQuery(
        'PRAGMA foreign_key_list(${HoldingTable.tableName})',
      ),
      hasLength(2),
    );
    final splitIndexes = await databases.first.rawQuery(
      'PRAGMA index_list(transaction_splits)',
    );
    expect(
      splitIndexes.map((index) => index['name']),
      contains('idx_transaction_splits_transaction_id'),
    );
    await SqliteAccountRepository(
      DatabaseHelper.instance,
    ).getAccounts().timeout(const Duration(seconds: 5));
    await SqliteTransactionRepository(
      DatabaseHelper.instance,
    ).getRecent().timeout(const Duration(seconds: 5));
    await SqliteSettingsRepository(
      DatabaseHelper.instance,
    ).getPreferences().timeout(const Duration(seconds: 5));
    await DatabaseHelper.instance.close();
  });
}
