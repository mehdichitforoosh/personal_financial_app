import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'tables/account_table.dart';
import 'tables/app_setting_table.dart';
import 'tables/budget_table.dart';
import 'tables/category_table.dart';
import 'tables/currency_table.dart';
import 'tables/ledger_entry_table.dart';
import 'tables/portfolio_table.dart';
import 'tables/transaction_table.dart';
import 'tables/transaction_split_table.dart';
import 'tables/transfer_table.dart';
import 'migration_runner.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _databaseName = 'personal_finance.db';
  static const int schemaVersion = 10;
  static final MigrationRunner _migrationRunner = MigrationRunner({
    1: _createSchema,
    2: _createSettings,
    3: _createTransfers,
    4: _createTransactionSplits,
    5: _createCategoryNameIndexes,
    6: _createBudgets,
    7: _createPortfolio,
    8: _upgradeCrossCurrencyTransfers,
    9: _addTransactionCorrectionLink,
    10: _addAccountNumberToAccountTable,
  });

  @visibleForTesting
  static MigrationRunner get migrationRunnerForTesting => _migrationRunner;

  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> get db async {
    if (_database?.isOpen ?? false) {
      return _database!;
    }

    final existingOpen = _openingDatabase;
    if (existingOpen != null) {
      return existingOpen;
    }

    final opening = _openPersistentDatabase();
    _openingDatabase = opening;
    try {
      final database = await opening;
      _database = database;
      return database;
    } finally {
      if (identical(_openingDatabase, opening)) {
        _openingDatabase = null;
      }
    }
  }

  Future<Database> _openPersistentDatabase() async {
    _configureDatabaseFactory();
    final databasePath = await getDatabasesPath();
    final filePath = path.join(databasePath, _databaseName);
    return _openDatabase(filePath);
  }

  Future<Database> initialize({bool inMemory = false}) async {
    if (!inMemory) {
      return db;
    }

    await close();
    _configureDatabaseFactory();
    _database = await _openDatabase(inMemoryDatabasePath);
    return _database!;
  }

  Future<void> close() async {
    final opening = _openingDatabase;
    if (opening != null) {
      await opening;
    }
    final database = _database;
    _database = null;
    if (database != null && database.isOpen) {
      await database.close();
    }
  }

  void _configureDatabaseFactory() {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<Database> _openDatabase(
    String filePath, {
    bool singleInstance = true,
  }) {
    return databaseFactory.openDatabase(
      filePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        singleInstance: singleInstance,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, version) =>
            _migrationRunner.create(database, version: version),
        onUpgrade: (database, oldVersion, newVersion) {
          return _migrationRunner.upgrade(
            database,
            fromVersion: oldVersion,
            toVersion: newVersion,
          );
        },
      ),
    );
  }

  Future<Database> openValidationDatabase() async {
    _configureDatabaseFactory();
    return _openDatabase(inMemoryDatabasePath, singleInstance: false);
  }

  static Future<void> _upgradeCrossCurrencyTransfers(
    Database database,
    int version,
  ) async {
    await database.execute('''
      CREATE TEMP TABLE transfer_rows_backup AS
      SELECT * FROM ${TransferTable.tableName}
    ''');
    await database.execute('''
      CREATE TEMP TABLE transfer_links_backup AS
      SELECT ${TransactionTable.id}, ${TransactionTable.transferId}
      FROM ${TransactionTable.tableName}
      WHERE ${TransactionTable.transferId} IS NOT NULL
    ''');
    await database.update(
      TransactionTable.tableName,
      {TransactionTable.transferId: null},
      where: '${TransactionTable.transferId} IS NOT NULL',
    );
    await database.execute('DROP TABLE ${TransferTable.tableName}');
    await database.execute(TransferTable.createCrossCurrencyTable);
    await database.execute('''
      INSERT INTO ${TransferTable.tableName} (
        ${TransferTable.id},
        ${TransferTable.sourceAccountId},
        ${TransferTable.destinationAccountId},
        ${TransferTable.sourceAmountMinor},
        ${TransferTable.sourceCurrencyCode},
        ${TransferTable.destinationAmountMinor},
        ${TransferTable.destinationCurrencyCode},
        ${TransferTable.occurredAtUtc},
        ${TransferTable.note},
        ${TransferTable.createdAt}
      )
      SELECT
        ${TransferTable.id},
        ${TransferTable.sourceAccountId},
        ${TransferTable.destinationAccountId},
        ${TransferTable.sourceAmountMinor},
        ${TransferTable.sourceCurrencyCode},
        ${TransferTable.destinationAmountMinor},
        ${TransferTable.destinationCurrencyCode},
        ${TransferTable.occurredAtUtc},
        ${TransferTable.note},
        ${TransferTable.createdAt}
      FROM transfer_rows_backup
    ''');
    await database.execute('''
      UPDATE ${TransactionTable.tableName}
      SET ${TransactionTable.transferId} = (
        SELECT ${TransactionTable.transferId}
        FROM transfer_links_backup
        WHERE transfer_links_backup.${TransactionTable.id} =
          ${TransactionTable.tableName}.${TransactionTable.id}
      )
      WHERE ${TransactionTable.id} IN (
        SELECT ${TransactionTable.id} FROM transfer_links_backup
      )
    ''');
    await database.execute('DROP TABLE transfer_rows_backup');
    await database.execute('DROP TABLE transfer_links_backup');
  }

  static Future<void> _addTransactionCorrectionLink(
    Database database,
    int version,
  ) async {
    await database.execute('''
      ALTER TABLE ${TransactionTable.tableName}
      ADD COLUMN correction_of_transaction_id TEXT
      REFERENCES ${TransactionTable.tableName}(${TransactionTable.id})
    ''');
  }

  static Future<void> _addAccountNumberToAccountTable(
    Database database,
    int version,
  ) async {
    await database.execute('''
      ALTER TABLE ${AccountTable.tableName}
      ADD COLUMN ${AccountTable.accountNumber} TEXT
    ''');
  }

  static Future<void> _createSchema(Database database, int version) async {
    await database.execute(CurrencyTable.createTable);
    await database.execute(AccountTable.createTable);
    await database.execute(AccountTable.createNameIndex);
    await database.execute(CategoryTable.createTable);
    await database.execute(TransactionTable.createTable);
    await database.execute(TransactionTable.createDateIndex);
    await database.execute(LedgerEntryTable.createTable);
    await database.execute(LedgerEntryTable.createAccountDateIndex);

    final now = DateTime.now().toUtc().toIso8601String();
    final batch = database.batch();
    for (final currency in CurrencyTable.seedCurrencies) {
      batch.insert(CurrencyTable.tableName, {
        ...currency,
        CurrencyTable.createdAt: now,
      });
    }
    for (final category in CategoryTable.seedCategories) {
      batch.insert(CategoryTable.tableName, {
        ...category,
        CategoryTable.createdAt: now,
      });
    }
    await batch.commit(noResult: true);
  }

  static Future<void> _createSettings(Database database, int version) async {
    await database.execute(AppSettingTable.createTable);
  }

  static Future<void> _createTransfers(Database database, int version) async {
    await database.execute(TransferTable.createTable);
    await database.execute(
      'ALTER TABLE ${TransactionTable.tableName} '
      'ADD COLUMN ${TransactionTable.transferId} TEXT '
      'REFERENCES ${TransferTable.tableName}(${TransferTable.id})',
    );
    await database.execute(
      'CREATE UNIQUE INDEX idx_transactions_transfer_id '
      'ON ${TransactionTable.tableName}(${TransactionTable.transferId}) '
      'WHERE ${TransactionTable.transferId} IS NOT NULL',
    );
  }

  static Future<void> _createTransactionSplits(
    Database database,
    int version,
  ) async {
    await database.execute(TransactionSplitTable.createTable);
    await database.execute(TransactionSplitTable.createTransactionIndex);
  }

  static Future<void> _createCategoryNameIndexes(
    Database database,
    int version,
  ) async {
    for (final index in CategoryTable.createCustomNameIndexes) {
      await database.execute(index);
    }
  }

  static Future<void> _createBudgets(Database database, int version) async {
    await database.execute(BudgetTable.createTable);
    await database.execute(BudgetTable.createMonthIndex);
    await database.execute(BudgetTable.createActiveIndex);
    await database.execute(BudgetCategoryTable.createTable);
    await database.execute(BudgetCategoryTable.createBudgetIndex);
    await database.execute(BudgetCategoryTable.createCategoryIndex);
  }

  static Future<void> _createPortfolio(Database database, int version) async {
    await database.execute(AssetTable.createTable);
    await database.execute(AssetTable.createActiveIndex);
    await database.execute(HoldingTable.createTable);
    await database.execute(HoldingTable.createAssetIndex);
    await database.execute(AssetValuationTable.createTable);
    await database.execute(AssetValuationTable.createLatestIndex);
  }
}
