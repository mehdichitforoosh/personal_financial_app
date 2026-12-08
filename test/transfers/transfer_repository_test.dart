import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/account_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/ledger_entry_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transfer_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_report.dart';
import 'package:personal_financial_app/features/transfers/data/sqlite_transfer_repository.dart';
import 'package:personal_financial_app/features/transfers/domain/create_transfer.dart';
import 'package:personal_financial_app/features/transfers/domain/transfer.dart';
import 'package:personal_financial_app/features/transfers/domain/transfer_failure.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteAccountRepository accountRepository;
  late SqliteTransactionRepository transactionRepository;
  late SqliteTransferRepository transferRepository;
  late CreateTransfer createTransfer;
  late String sourceAccountId;
  late String destinationAccountId;

  Future<String> createAccount({
    required String name,
    String currencyCode = 'IRR',
    int openingBalanceMinor = 0,
  }) async {
    await CreateAccount(accountRepository)(
      name: name,
      type: AccountType.bank,
      currencyCode: currencyCode,
      openingBalanceMinor: openingBalanceMinor,
      openingBalanceDate: DateTime(2026, 12, 1),
    );
    final accounts = await accountRepository.getAccounts();
    return accounts.singleWhere((account) => account.name == name).id;
  }

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    accountRepository = SqliteAccountRepository(databaseHelper);
    transactionRepository = SqliteTransactionRepository(databaseHelper);
    transferRepository = SqliteTransferRepository(databaseHelper);
    createTransfer = CreateTransfer(transferRepository);
    sourceAccountId = await createAccount(
      name: 'Source',
      openingBalanceMinor: 10000,
    );
    destinationAccountId = await createAccount(
      name: 'Destination',
      openingBalanceMinor: 2000,
    );
  });

  Future<void> checkNoTransferWrites() async {
    final database = await databaseHelper.db;
    expect(await database.query(TransferTable.tableName), isEmpty);
    expect(await database.query(TransactionTable.tableName), isEmpty);
    expect(await database.query(LedgerEntryTable.tableName), isEmpty);
  }

  tearDown(() async {
    await databaseHelper.close();
  });

  test(
    'posts an auditable transfer and both linked movements atomically',
    () async {
      await createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: 3500,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2, 15),
        note: '  Savings  ',
      );

      final database = await databaseHelper.db;
      final transfer = (await database.query(TransferTable.tableName)).single;
      final transaction = (await database.query(
        TransactionTable.tableName,
      )).single;
      final ledger = await database.query(
        LedgerEntryTable.tableName,
        orderBy: '${LedgerEntryTable.accountId} ASC',
      );
      final accounts = await accountRepository.getAccounts();

      expect(transfer[TransferTable.sourceAccountId], sourceAccountId);
      expect(
        transfer[TransferTable.destinationAccountId],
        destinationAccountId,
      );
      expect(transfer[TransferTable.sourceAmountMinor], 3500);
      expect(transfer[TransferTable.destinationAmountMinor], 3500);
      expect(transfer[TransferTable.note], 'Savings');
      expect(transaction[TransactionTable.transactionType], 'transfer');
      expect(
        transaction[TransactionTable.transferId],
        transfer[TransferTable.id],
      );
      expect(transaction[TransactionTable.accountId], isNull);
      expect(transaction[TransactionTable.categoryId], isNull);
      expect(ledger, hasLength(2));
      expect(
        ledger.map((entry) => entry[LedgerEntryTable.amountMinorSigned]),
        containsAll([-3500, 3500]),
      );
      expect(
        ledger.singleWhere(
          (entry) => entry[LedgerEntryTable.accountId] == sourceAccountId,
        )[LedgerEntryTable.amountMinorSigned],
        -3500,
      );
      expect(
        ledger.singleWhere(
          (entry) => entry[LedgerEntryTable.accountId] == destinationAccountId,
        )[LedgerEntryTable.amountMinorSigned],
        3500,
      );
      expect(
        ledger.every(
          (entry) =>
              entry[LedgerEntryTable.transactionId] ==
              transfer[TransferTable.id],
        ),
        isTrue,
      );
      expect(
        accounts
            .singleWhere((account) => account.id == sourceAccountId)
            .currentBalanceMinor,
        6500,
      );
      expect(
        accounts
            .singleWhere((account) => account.id == destinationAccountId)
            .currentBalanceMinor,
        5500,
      );
      expect(await transactionRepository.getRecent(), isNotEmpty);
      expect((await transactionRepository.getRecent()).single.kind, TransactionKind.transfer);
      final report = await transactionRepository.getReport(
        TransactionReportQuery(
          startDate: DateTime(2026, 12, 2),
          endDate: DateTime(2026, 12, 2),
          granularity: ReportGranularity.daily,
        ),
      );
      expect(report.totals, isEmpty);
    },
  );

  test('rejects same-account transfers before persistence', () async {
    await expectLater(
      createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: sourceAccountId,
        amountMinor: 1,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      ),
      throwsArgumentError,
    );
    await checkNoTransferWrites();
  });

  test('rejects zero and negative amounts before persistence', () async {
    for (final amount in [0, -1]) {
      await expectLater(
        createTransfer(
          sourceAccountId: sourceAccountId,
          destinationAccountId: destinationAccountId,
          amountMinor: amount,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 2),
        ),
        throwsArgumentError,
      );
    }
    await checkNoTransferWrites();
  });

  test('rejects currency mismatch explicitly', () async {
    final usdAccountId = await createAccount(
      name: 'USD account',
      currencyCode: 'USD',
    );
    await expectLater(
      createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: usdAccountId,
        amountMinor: 1,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      ),
      throwsA(
        isA<TransferException>().having(
          (error) => error.failure,
          'failure',
          TransferFailure.currencyMismatch,
        ),
      ),
    );
    await checkNoTransferWrites();
  });

  test(
    'posts explicit cross-currency amounts and stores exact derived rate',
    () async {
      final usdAccountId = await createAccount(
        name: 'USD source',
        currencyCode: 'USD',
        openingBalanceMinor: 250000,
      );
      final irrAccountId = await createAccount(
        name: 'IRR destination',
        currencyCode: 'IRR',
        openingBalanceMinor: 1000,
      );
      await createTransfer(
        sourceAccountId: usdAccountId,
        destinationAccountId: irrAccountId,
        amountMinor: 10000,
        currencyCode: 'USD',
        destinationAmountMinor: 4200000,
        destinationCurrencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      );

      final database = await databaseHelper.db;
      final transfer = (await database.query(TransferTable.tableName)).single;
      final ledger = await database.query(
        LedgerEntryTable.tableName,
        orderBy: '${LedgerEntryTable.accountId} ASC',
      );
      final accounts = await accountRepository.getAccounts();

      expect(transfer[TransferTable.sourceAmountMinor], 10000);
      expect(transfer[TransferTable.destinationAmountMinor], 4200000);
      expect(transfer[TransferTable.sourceCurrencyCode], 'USD');
      expect(transfer[TransferTable.destinationCurrencyCode], 'IRR');
      expect(transfer[TransferTable.exchangeRateNumerator], '42000');
      expect(transfer[TransferTable.exchangeRateDenominator], '1');
      expect(
        ledger.map((entry) => entry[LedgerEntryTable.amountMinorSigned]),
        containsAll([-10000, 4200000]),
      );
      expect(
        accounts
            .singleWhere((account) => account.id == usdAccountId)
            .currentBalanceMinor,
        240000,
      );
      expect(
        accounts
            .singleWhere((account) => account.id == irrAccountId)
            .currentBalanceMinor,
        4201000,
      );
    },
  );

  test('rejects missing source and destination accounts', () async {
    for (final ids in [
      ('missing-source', destinationAccountId),
      (sourceAccountId, 'missing-destination'),
    ]) {
      await expectLater(
        createTransfer(
          sourceAccountId: ids.$1,
          destinationAccountId: ids.$2,
          amountMinor: 1,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 2),
        ),
        throwsA(isA<TransferException>()),
      );
    }
    await checkNoTransferWrites();
  });

  test('rejects archived source and destination accounts', () async {
    final database = await databaseHelper.db;
    await database.update(
      AccountTable.tableName,
      {AccountTable.isArchived: 1},
      where: '${AccountTable.id} = ?',
      whereArgs: [sourceAccountId],
    );
    await expectLater(
      createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: 1,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      ),
      throwsA(
        isA<TransferException>().having(
          (error) => error.failure,
          'failure',
          TransferFailure.sourceUnavailable,
        ),
      ),
    );
    await database.update(
      AccountTable.tableName,
      {AccountTable.isArchived: 0},
      where: '${AccountTable.id} = ?',
      whereArgs: [sourceAccountId],
    );
    await database.update(
      AccountTable.tableName,
      {AccountTable.isArchived: 1},
      where: '${AccountTable.id} = ?',
      whereArgs: [destinationAccountId],
    );
    await expectLater(
      createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: 1,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      ),
      throwsA(
        isA<TransferException>().having(
          (error) => error.failure,
          'failure',
          TransferFailure.destinationUnavailable,
        ),
      ),
    );
    await checkNoTransferWrites();
  });

  test(
    'duplicate transfer ID leaves original transfer and entries unchanged',
    () async {
      final transfer = Transfer(
        id: 'duplicate-transfer',
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: 100,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      );
      await transferRepository.create(transfer);
      await expectLater(transferRepository.create(transfer), throwsA(anything));

      final database = await databaseHelper.db;
      expect(await database.query(TransferTable.tableName), hasLength(1));
      expect(await database.query(TransactionTable.tableName), hasLength(1));
      expect(await database.query(LedgerEntryTable.tableName), hasLength(2));
      expect(
        (await accountRepository.getAccounts())
            .singleWhere((account) => account.id == sourceAccountId)
            .currentBalanceMinor,
        9900,
      );
    },
  );

  test('rolls back all rows if either ledger movement fails', () async {
    final database = await databaseHelper.db;
    await database.execute('''
      CREATE TRIGGER reject_transfer_destination
      BEFORE INSERT ON ${LedgerEntryTable.tableName}
      WHEN NEW.${LedgerEntryTable.entryRole} = 'transfer_destination'
      BEGIN
        SELECT RAISE(ABORT, 'forced ledger failure');
      END
    ''');
    await expectLater(
      createTransfer(
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: 100,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      ),
      throwsA(anything),
    );
    await checkNoTransferWrites();
    expect(
      (await accountRepository.getAccounts())
          .singleWhere((account) => account.id == sourceAccountId)
          .currentBalanceMinor,
      10000,
    );
  });

  test(
    'stores exact int64 maximum transfer amounts and signed movements',
    () async {
      const largestSqliteInteger = 9223372036854775807;
      final source = await createAccount(name: 'Large source');
      final destination = await createAccount(name: 'Large destination');
      await createTransfer(
        sourceAccountId: source,
        destinationAccountId: destination,
        amountMinor: largestSqliteInteger,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      );

      final database = await databaseHelper.db;
      final transfer = (await database.query(TransferTable.tableName)).single;
      final ledger = await database.query(LedgerEntryTable.tableName);
      expect(transfer[TransferTable.sourceAmountMinor], largestSqliteInteger);
      expect(
        ledger.map((entry) => entry[LedgerEntryTable.amountMinorSigned]),
        containsAll([-largestSqliteInteger, largestSqliteInteger]),
      );
      final accounts = await accountRepository.getAccounts();
      expect(
        accounts
            .singleWhere((account) => account.id == source)
            .currentBalanceMinor,
        -largestSqliteInteger,
      );
      expect(
        accounts
            .singleWhere((account) => account.id == destination)
            .currentBalanceMinor,
        largestSqliteInteger,
      );
    },
  );
}
