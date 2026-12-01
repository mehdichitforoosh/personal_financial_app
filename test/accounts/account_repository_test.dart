import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/currency_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteAccountRepository repository;

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    repository = SqliteAccountRepository(databaseHelper);
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  test('creates finance tables and seeds supported currencies', () async {
    final database = await databaseHelper.db;
    final currencies = await database.query(CurrencyTable.tableName);

    expect(currencies.map((row) => row[CurrencyTable.code]), contains('IRR'));
    expect(currencies.map((row) => row[CurrencyTable.code]), contains('TOMAN'));
    final toman = currencies.singleWhere(
      (row) => row[CurrencyTable.code] == 'TOMAN',
    );
    expect(toman[CurrencyTable.irrEquivalentNumerator], 10);
    expect(toman[CurrencyTable.irrEquivalentDenominator], 1);
  });

  test('creates and reads an account using exact integer amounts', () async {
    final createAccount = CreateAccount(repository);
    await createAccount(
      name: '  Daily account  ',
      type: AccountType.bank,
      currencyCode: 'IRR',
      openingBalanceMinor: 1234567890123,
      openingBalanceDate: DateTime(2026, 12, 1),
    );

    final accounts = await repository.getAccounts();

    expect(accounts, hasLength(1));
    expect(accounts.single.name, 'Daily account');
    expect(accounts.single.openingBalanceMinor, 1234567890123);
    expect(accounts.single.currentBalanceMinor, 1234567890123);
    expect(accounts.single.currencyCode, 'IRR');
  });

  test('rejects account creation with an unknown currency', () async {
    final account = Account(
      id: 'invalid-currency-account',
      name: 'Invalid',
      type: AccountType.other,
      currencyCode: 'UNKNOWN',
      openingBalanceMinor: 0,
      currentBalanceMinor: 0,
      openingBalanceDate: DateTime(2026, 12, 1),
    );

    await expectLater(
      repository.createAccount(account),
      throwsA(isA<DatabaseException>()),
    );
    expect(await repository.getAccounts(), isEmpty);
  });
}
