import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/budget_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/portfolio_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/settings/data/sqlite_settings_repository.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';

void main() {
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
    expect(version.single['user_version'], 7);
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
