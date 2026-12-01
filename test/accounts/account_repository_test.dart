import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/currency_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/account_history_entry.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transfers/data/sqlite_transfer_repository.dart';
import 'package:personal_financial_app/features/transfers/domain/transfer.dart';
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

  test(
    'metadata update preserves opening values and derived balance',
    () async {
      final createAccount = CreateAccount(repository);
      await createAccount(
        name: 'Before',
        type: AccountType.bank,
        currencyCode: 'IRR',
        openingBalanceMinor: 12500,
        openingBalanceDate: DateTime(2026, 11, 1),
      );
      final account = (await repository.getAccounts()).single;
      await SqliteTransactionRepository(databaseHelper).create(
        FinancialTransaction(
          id: 'metadata-update-income',
          kind: TransactionKind.income,
          accountId: account.id,
          categoryId: 'income_salary',
          amountMinor: 3000,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
      );

      await repository.updateAccount(
        id: account.id,
        name: 'After',
        type: AccountType.savings,
      );

      final updated = (await repository.getAccounts()).single;
      expect(updated.name, 'After');
      expect(updated.type, AccountType.savings);
      expect(updated.currencyCode, 'IRR');
      expect(updated.openingBalanceMinor, 12500);
      expect(updated.openingBalanceDate, DateTime(2026, 11, 1));
      expect(updated.currentBalanceMinor, 15500);
    },
  );

  test(
    'archive excludes active list but retains account and ledger history',
    () async {
      await CreateAccount(repository)(
        name: 'Archived account',
        type: AccountType.cash,
        currencyCode: 'IRR',
        openingBalanceMinor: 10000,
        openingBalanceDate: DateTime(2026, 11, 1),
      );
      final account = (await repository.getAccounts()).single;
      await SqliteTransactionRepository(databaseHelper).create(
        FinancialTransaction(
          id: 'retained-income',
          kind: TransactionKind.income,
          accountId: account.id,
          categoryId: 'income_salary',
          amountMinor: 2000,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
      );

      await repository.archiveAccount(account.id);

      expect(await repository.getAccounts(), isEmpty);
      expect((await repository.getAccountById(account.id))?.isArchived, isTrue);
      final history = await repository.getAccountHistory(account.id);
      expect(history, hasLength(1));
      expect(history.single.kind, AccountHistoryKind.income);
      expect(history.single.amountMinor, 2000);
      final database = await databaseHelper.db;
      expect(await database.query('ledger_entries'), hasLength(1));
      await expectLater(
        repository.archiveAccount(account.id),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        repository.updateAccount(
          id: account.id,
          name: 'No longer active',
          type: AccountType.other,
        ),
        throwsA(isA<StateError>()),
      );
    },
  );

  test(
    'account history separates income, expense, and transfer directions',
    () async {
      final createAccount = CreateAccount(repository);
      for (final (name, opening) in [
        ('Source account', 10000),
        ('Target account', 0),
      ]) {
        await createAccount(
          name: name,
          type: AccountType.bank,
          currencyCode: 'IRR',
          openingBalanceMinor: opening,
          openingBalanceDate: DateTime(2026, 11, 1),
        );
      }
      final accounts = await repository.getAccounts();
      final source = accounts.singleWhere(
        (account) => account.name == 'Source account',
      );
      final target = accounts.singleWhere(
        (account) => account.name == 'Target account',
      );
      final transactions = SqliteTransactionRepository(databaseHelper);
      await transactions.create(
        FinancialTransaction(
          id: 'history-income',
          kind: TransactionKind.income,
          accountId: source.id,
          categoryId: 'income_salary',
          amountMinor: 500,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
      );
      await transactions.create(
        FinancialTransaction(
          id: 'history-expense',
          kind: TransactionKind.expense,
          accountId: source.id,
          categoryId: 'expense_food',
          amountMinor: 300,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 2),
        ),
      );
      await SqliteTransferRepository(databaseHelper).create(
        Transfer(
          id: 'history-transfer',
          sourceAccountId: source.id,
          destinationAccountId: target.id,
          amountMinor: 700,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 3),
        ),
      );

      final sourceHistory = await repository.getAccountHistory(source.id);
      final targetHistory = await repository.getAccountHistory(target.id);

      expect(sourceHistory.map((entry) => entry.kind), [
        AccountHistoryKind.transferSent,
        AccountHistoryKind.expense,
        AccountHistoryKind.income,
      ]);
      expect(sourceHistory.first.amountMinor, 700);
      expect(sourceHistory.first.otherAccountName, 'Target account');
      expect(targetHistory, hasLength(1));
      expect(targetHistory.single.kind, AccountHistoryKind.transferReceived);
      expect(targetHistory.single.amountMinor, 700);
      expect(targetHistory.single.otherAccountName, 'Source account');
      expect((await transactions.getHistory()).map((entry) => entry.kind), [
        TransactionKind.expense,
        TransactionKind.income,
      ]);
    },
  );

  test(
    'account history enforces a bounded page size and nonnegative offset',
    () async {
      await expectLater(
        repository.getAccountHistory('unused', limit: 501),
        throwsArgumentError,
      );
      await expectLater(
        repository.getAccountHistory('unused', offset: -1),
        throwsArgumentError,
      );
    },
  );
}
