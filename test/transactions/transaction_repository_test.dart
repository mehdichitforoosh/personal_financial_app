import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/account_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/category_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/ledger_entry_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_split_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/create_financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/create_split_expense.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_report.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteAccountRepository accountRepository;
  late SqliteTransactionRepository transactionRepository;
  late String accountId;

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    accountRepository = SqliteAccountRepository(databaseHelper);
    transactionRepository = SqliteTransactionRepository(databaseHelper);
    await CreateAccount(accountRepository)(
      name: 'Main account',
      type: AccountType.bank,
      currencyCode: 'IRR',
      openingBalanceMinor: 10000,
      openingBalanceDate: DateTime(2026, 12, 1),
    );
    accountId = (await accountRepository.getAccounts()).single.id;
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  test(
    'income and expense update the ledger and derived account balance',
    () async {
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );
      await createTransaction(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_food',
        amountMinor: 2500,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1, 10),
        payee: 'Market',
      );
      await createTransaction(
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'income_salary',
        amountMinor: 5000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1, 12),
      );

      final account = (await accountRepository.getAccounts()).single;
      final recent = await transactionRepository.getRecent();

      expect(account.currentBalanceMinor, 12500);
      expect(recent, hasLength(2));
      expect(recent.first.kind, TransactionKind.income);
      expect(recent.last.kind, TransactionKind.expense);
    },
  );

  test(
    'report keeps currencies separate and attributes split expenses',
    () async {
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );
      final createSplit = CreateSplitExpense(createTransaction);
      await createTransaction(
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'income_salary',
        amountMinor: 12000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1, 10),
      );
      await createSplit(
        accountId: accountId,
        amountMinor: 9000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 3, 10),
        splits: const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 5000),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 4000),
        ],
      );
      await createTransaction(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_food',
        amountMinor: 7000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 11, 30, 23, 59),
      );
      await CreateAccount(accountRepository)(
        name: 'Dollar account',
        type: AccountType.bank,
        currencyCode: 'USD',
        openingBalanceMinor: 0,
        openingBalanceDate: DateTime(2026, 12, 1),
      );
      final usdAccount = (await accountRepository.getAccounts()).singleWhere(
        (account) => account.currencyCode == 'USD',
      );
      await createTransaction(
        kind: TransactionKind.income,
        accountId: usdAccount.id,
        categoryId: 'income_salary',
        amountMinor: 200,
        currencyCode: 'USD',
        occurredAt: DateTime(2026, 12, 1, 12),
      );

      final report = await transactionRepository.getReport(
        TransactionReportQuery(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 3),
          granularity: ReportGranularity.daily,
        ),
      );

      expect(report.currencyCodes, ['IRR', 'USD']);
      final totals = report.totalsFor('IRR')!;
      expect(totals.incomeMinor, 12000);
      expect(totals.expenseMinor, 9000);
      expect(totals.transactionCount, 2);
      expect(report.periodsFor('IRR'), hasLength(3));
      expect(report.periodsFor('IRR').last.incomeMinor, 0);
      expect(report.totalsFor('USD')!.incomeMinor, 200);
      expect(report.totalsFor('USD')!.expenseMinor, 0);
      expect(
        report.expensesFor('IRR').map((expense) => expense.categoryId),
        containsAll(['expense_food', 'expense_transport']),
      );
      expect(
        report.expensesFor('IRR').map((expense) => expense.amountMinor),
        containsAll([5000, 4000]),
      );
      final weeklyReport = await transactionRepository.getReport(
        TransactionReportQuery(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 3),
          granularity: ReportGranularity.weekly,
        ),
      );
      expect(weeklyReport.periodsFor('IRR'), hasLength(1));
      expect(
        weeklyReport.periodsFor('IRR').single.periodStart,
        DateTime(2026, 11, 30),
      );
      final monthlyReport = await transactionRepository.getReport(
        TransactionReportQuery(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 3),
          granularity: ReportGranularity.monthly,
        ),
      );
      expect(monthlyReport.periodsFor('IRR'), hasLength(1));
      expect(
        monthlyReport.periodsFor('IRR').single.periodStart,
        DateTime(2026, 12),
      );
      final yearlyReport = await transactionRepository.getReport(
        TransactionReportQuery(
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 3),
          granularity: ReportGranularity.yearly,
        ),
      );
      expect(yearlyReport.periodsFor('IRR'), hasLength(1));
      expect(yearlyReport.periodsFor('IRR').single.periodStart, DateTime(2026));
      await expectLater(
        transactionRepository.getReport(
          TransactionReportQuery(
            startDate: DateTime(2026, 12, 4),
            endDate: DateTime(2026, 12, 3),
            granularity: ReportGranularity.daily,
          ),
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'invalid currency does not partially post transaction or ledger',
    () async {
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );

      await expectLater(
        createTransaction(
          kind: TransactionKind.expense,
          accountId: accountId,
          categoryId: 'expense_food',
          amountMinor: 2500,
          currencyCode: 'USD',
          occurredAt: DateTime(2026, 12, 1),
        ),
        throwsStateError,
      );

      final database = await databaseHelper.db;
      expect(await database.query(TransactionTable.tableName), isEmpty);
      expect(await database.query(LedgerEntryTable.tableName), isEmpty);
      expect(
        (await accountRepository.getAccounts()).single.currentBalanceMinor,
        10000,
      );
    },
  );

  test(
    'rejects zero and negative transaction amounts before persistence',
    () async {
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );

      for (final amount in [0, -1]) {
        await expectLater(
          createTransaction(
            kind: TransactionKind.expense,
            accountId: accountId,
            categoryId: 'expense_food',
            amountMinor: amount,
            currencyCode: 'IRR',
            occurredAt: DateTime(2026, 12, 1),
          ),
          throwsArgumentError,
        );
      }

      final database = await databaseHelper.db;
      expect(await database.query(TransactionTable.tableName), isEmpty);
      expect(await database.query(LedgerEntryTable.tableName), isEmpty);
    },
  );

  test('posts the smallest valid amount and trims optional text', () async {
    await CreateFinancialTransaction(transactionRepository)(
      kind: TransactionKind.expense,
      accountId: accountId,
      categoryId: 'expense_food',
      amountMinor: 1,
      currencyCode: 'IRR',
      occurredAt: DateTime(2026, 12, 1),
      payee: '  Shop  ',
      note: '   ',
    );

    final database = await databaseHelper.db;
    final transaction = (await database.query(
      TransactionTable.tableName,
    )).single;
    final ledger = (await database.query(LedgerEntryTable.tableName)).single;
    expect(transaction[TransactionTable.amountMinor], 1);
    expect(transaction[TransactionTable.payee], 'Shop');
    expect(transaction[TransactionTable.note], isNull);
    expect(ledger[LedgerEntryTable.amountMinorSigned], -1);
    expect(
      (await accountRepository.getAccounts()).single.currentBalanceMinor,
      9999,
    );
  });

  test(
    'preserves int64 maximum amounts and exact offsetting ledger entries',
    () async {
      const largestSqliteInteger = 9223372036854775807;
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );

      await createTransaction(
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'income_salary',
        amountMinor: largestSqliteInteger,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1),
      );
      await createTransaction(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_food',
        amountMinor: largestSqliteInteger,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1),
      );

      final database = await databaseHelper.db;
      final ledger = await database.query(LedgerEntryTable.tableName);
      expect(
        ledger.map((entry) => entry[LedgerEntryTable.amountMinorSigned]),
        containsAll([largestSqliteInteger, -largestSqliteInteger]),
      );
      expect(
        (await accountRepository.getAccounts()).single.currentBalanceMinor,
        10000,
      );
    },
  );

  test(
    'rejects unavailable accounts and categories without partial writes',
    () async {
      final database = await databaseHelper.db;
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );

      await database.update(
        AccountTable.tableName,
        {AccountTable.isArchived: 1},
        where: '${AccountTable.id} = ?',
        whereArgs: [accountId],
      );
      await expectLater(
        createTransaction(
          kind: TransactionKind.expense,
          accountId: accountId,
          categoryId: 'expense_food',
          amountMinor: 100,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
        throwsStateError,
      );

      await database.update(
        AccountTable.tableName,
        {AccountTable.isArchived: 0},
        where: '${AccountTable.id} = ?',
        whereArgs: [accountId],
      );
      await database.update(
        CategoryTable.tableName,
        {CategoryTable.isArchived: 1},
        where: '${CategoryTable.id} = ?',
        whereArgs: ['expense_food'],
      );
      await expectLater(
        createTransaction(
          kind: TransactionKind.expense,
          accountId: accountId,
          categoryId: 'expense_food',
          amountMinor: 100,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
        throwsStateError,
      );

      await expectLater(
        createTransaction(
          kind: TransactionKind.expense,
          accountId: accountId,
          categoryId: 'income_salary',
          amountMinor: 100,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
        ),
        throwsStateError,
      );
      expect(await database.query(TransactionTable.tableName), isEmpty);
      expect(await database.query(LedgerEntryTable.tableName), isEmpty);
    },
  );

  test(
    'duplicate transaction IDs roll back without adding a ledger entry',
    () async {
      final transaction = FinancialTransaction(
        id: 'duplicate-id',
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'income_salary',
        amountMinor: 100,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1),
      );
      await transactionRepository.create(transaction);

      await expectLater(
        transactionRepository.create(transaction),
        throwsA(anything),
      );

      final database = await databaseHelper.db;
      expect(await database.query(TransactionTable.tableName), hasLength(1));
      expect(await database.query(LedgerEntryTable.tableName), hasLength(1));
      expect(
        (await accountRepository.getAccounts()).single.currentBalanceMinor,
        10100,
      );
    },
  );

  test(
    'split expense persists allocations and exactly one ledger movement',
    () async {
      await CreateSplitExpense(
        CreateFinancialTransaction(transactionRepository),
      )(
        accountId: accountId,
        amountMinor: 1000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1, 13),
        splits: const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 400),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 600),
        ],
      );

      final database = await databaseHelper.db;
      final transaction = (await database.query(
        TransactionTable.tableName,
      )).single;
      final splits = await database.query(TransactionSplitTable.tableName);
      final ledger = await database.query(LedgerEntryTable.tableName);
      final recent = (await transactionRepository.getRecent()).single;
      expect(transaction[TransactionTable.categoryId], isNull);
      expect(splits, hasLength(2));
      expect(
        splits.map((split) => split[TransactionSplitTable.amountMinor]),
        containsAll([400, 600]),
      );
      expect(ledger, hasLength(1));
      expect(ledger.single[LedgerEntryTable.amountMinorSigned], -1000);
      expect(recent.isSplit, isTrue);
      expect(recent.categoryNameEn, isEmpty);
      expect(
        (await accountRepository.getAccounts()).single.currentBalanceMinor,
        9000,
      );
    },
  );

  test(
    'rejects split amount mismatch, zero, negative, and duplicate categories',
    () async {
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );
      final badSplits = <List<TransactionSplit>>[
        const [TransactionSplit(categoryId: 'expense_food', amountMinor: 1000)],
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 400),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 599),
        ],
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 0),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 1000),
        ],
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: -1),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 1001),
        ],
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 400),
          TransactionSplit(categoryId: 'expense_food', amountMinor: 600),
        ],
      ];
      for (final splits in badSplits) {
        await expectLater(
          createTransaction(
            kind: TransactionKind.expense,
            accountId: accountId,
            categoryId: null,
            amountMinor: 1000,
            currencyCode: 'IRR',
            occurredAt: DateTime(2026, 12, 1),
            splits: splits,
          ),
          throwsArgumentError,
        );
      }
      await expectLater(
        CreateSplitExpense(CreateFinancialTransaction(transactionRepository))(
          accountId: accountId,
          amountMinor: 1000,
          currencyCode: 'IRR',
          occurredAt: DateTime(2026, 12, 1),
          splits: const [],
        ),
        throwsArgumentError,
      );

      final database = await databaseHelper.db;
      expect(await database.query(TransactionTable.tableName), isEmpty);
      expect(await database.query(TransactionSplitTable.tableName), isEmpty);
      expect(await database.query(LedgerEntryTable.tableName), isEmpty);
    },
  );

  test(
    'rejects missing, archived, and wrong-type split categories atomically',
    () async {
      final database = await databaseHelper.db;
      final createTransaction = CreateFinancialTransaction(
        transactionRepository,
      );
      final scenarios = <List<TransactionSplit>>[
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 500),
          TransactionSplit(categoryId: 'missing_category', amountMinor: 500),
        ],
        const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 500),
          TransactionSplit(categoryId: 'income_salary', amountMinor: 500),
        ],
      ];
      await database.update(
        CategoryTable.tableName,
        {CategoryTable.isArchived: 1},
        where: '${CategoryTable.id} = ?',
        whereArgs: ['expense_transport'],
      );
      final archived = const [
        TransactionSplit(categoryId: 'expense_food', amountMinor: 500),
        TransactionSplit(categoryId: 'expense_transport', amountMinor: 500),
      ];

      for (final splits in [...scenarios, archived]) {
        await expectLater(
          createTransaction(
            kind: TransactionKind.expense,
            accountId: accountId,
            categoryId: null,
            amountMinor: 1000,
            currencyCode: 'IRR',
            occurredAt: DateTime(2026, 12, 1),
            splits: splits,
          ),
          throwsStateError,
        );
        expect(await database.query(TransactionTable.tableName), isEmpty);
        expect(await database.query(TransactionSplitTable.tableName), isEmpty);
        expect(await database.query(LedgerEntryTable.tableName), isEmpty);
      }
    },
  );

  test('rolls back header and allocations if a split insert fails', () async {
    final database = await databaseHelper.db;
    await database.execute('''
      CREATE TRIGGER reject_test_split
      BEFORE INSERT ON ${TransactionSplitTable.tableName}
      BEGIN
        SELECT RAISE(ABORT, 'test split failure');
      END
    ''');

    await expectLater(
      CreateFinancialTransaction(transactionRepository)(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: null,
        amountMinor: 1000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1),
        splits: const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 400),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 600),
        ],
      ),
      throwsA(anything),
    );
    expect(await database.query(TransactionTable.tableName), isEmpty);
    expect(await database.query(TransactionSplitTable.tableName), isEmpty);
    expect(await database.query(LedgerEntryTable.tableName), isEmpty);
    expect(
      (await accountRepository.getAccounts()).single.currentBalanceMinor,
      10000,
    );
  });

  test('split allocations preserve the largest SQLite int64 amount', () async {
    const largestSqliteInteger = 9223372036854775807;
    await CreateFinancialTransaction(transactionRepository)(
      kind: TransactionKind.expense,
      accountId: accountId,
      categoryId: null,
      amountMinor: largestSqliteInteger,
      currencyCode: 'IRR',
      occurredAt: DateTime(2026, 12, 1),
      splits: const [
        TransactionSplit(
          categoryId: 'expense_food',
          amountMinor: 9223372036854775806,
        ),
        TransactionSplit(categoryId: 'expense_transport', amountMinor: 1),
      ],
    );

    final database = await databaseHelper.db;
    final splits = await database.query(TransactionSplitTable.tableName);
    final ledger = (await database.query(LedgerEntryTable.tableName)).single;
    expect(
      splits.map((split) => split[TransactionSplitTable.amountMinor]).toSet(),
      {9223372036854775806, 1},
    );
    expect(ledger[LedgerEntryTable.amountMinorSigned], -largestSqliteInteger);
  });

  test('transaction query limits reject out-of-range values', () async {
    await expectLater(
      transactionRepository.getRecent(limit: 0),
      throwsArgumentError,
    );
    await expectLater(
      transactionRepository.getRecent(limit: 101),
      throwsArgumentError,
    );
    await expectLater(
      transactionRepository.getHistory(limit: 0),
      throwsArgumentError,
    );
    await expectLater(
      transactionRepository.getHistory(limit: 501),
      throwsArgumentError,
    );
  });

  test(
    'monthly cash flow groups posted income and expenses by currency and local date',
    () async {
      await _insertCashFlowRow(
        id: 'previous-year',
        type: 'expense',
        amount: 700,
        currency: 'IRR',
        localDate: '2023-12-31',
      );
      await _insertCashFlowRow(
        id: 'month-start-income',
        type: 'income',
        amount: 100,
        currency: 'IRR',
        localDate: '2024-01-01',
        timestamp: '2024-02-01T00:30:00.000Z',
      );
      await _insertCashFlowRow(
        id: 'split-expense',
        type: 'expense',
        amount: 300,
        currency: 'IRR',
        localDate: '2024-01-15',
        splits: const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 125),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 175),
        ],
      );
      await _insertCashFlowRow(
        id: 'future-current-month',
        type: 'expense',
        amount: 200,
        currency: 'IRR',
        localDate: '2024-01-16',
      );
      await _insertCashFlowRow(
        id: 'usd-income',
        type: 'income',
        amount: 5000,
        currency: 'USD',
        localDate: '2024-01-10',
      );
      await _insertCashFlowRow(
        id: 'usd-expense',
        type: 'expense',
        amount: 1000,
        currency: 'USD',
        localDate: '2024-01-12',
      );
      await _insertCashFlowRow(
        id: 'transfer',
        type: 'transfer',
        amount: 900,
        currency: 'IRR',
        localDate: '2024-01-14',
      );
      await _insertCashFlowRow(
        id: 'draft-income',
        type: 'income',
        amount: 400,
        currency: 'IRR',
        localDate: '2024-01-14',
        status: 'draft',
      );
      await _insertCashFlowRow(
        id: 'voided-expense',
        type: 'expense',
        amount: 500,
        currency: 'IRR',
        localDate: '2024-01-14',
        status: 'voided',
      );
      await _insertCashFlowRow(
        id: 'next-month',
        type: 'income',
        amount: 8000,
        currency: 'USD',
        localDate: '2024-02-01',
        timestamp: '2024-01-31T23:30:00.000Z',
      );

      final totals = await transactionRepository.getMonthlyCashFlow(
        now: DateTime(2024, 1, 15, 23, 59),
      );
      expect(totals, hasLength(2));
      expect(
        totals.map(
          (item) => (item.currencyCode, item.incomeMinor, item.expenseMinor),
        ),
        [('IRR', 100, 300), ('USD', 5000, 1000)],
      );
    },
  );

  test(
    'search applies text, category, amount, and date filters safely',
    () async {
      final create = CreateFinancialTransaction(transactionRepository);
      await create(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_food',
        amountMinor: 120,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2, 10),
        payee: 'Market 100%',
        note: 'weekly shop',
      );
      await create(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_transport',
        amountMinor: 250,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 3, 10),
        payee: 'Taxi',
      );
      await CreateSplitExpense(create)(
        accountId: accountId,
        amountMinor: 500,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 4, 10),
        splits: const [
          TransactionSplit(categoryId: 'expense_food', amountMinor: 200),
          TransactionSplit(categoryId: 'expense_transport', amountMinor: 300),
        ],
      );
      await create(
        kind: TransactionKind.income,
        accountId: accountId,
        categoryId: 'income_salary',
        amountMinor: 250,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 4, 11),
        payee: 'Employer',
      );

      final textResults = await transactionRepository.searchTransactions(
        const TransactionHistoryFilter(query: '100%'),
      );
      expect(textResults, hasLength(1));
      expect(textResults.single.amountMinor, 120);

      final categoryResults = await transactionRepository.searchTransactions(
        const TransactionHistoryFilter(
          kind: TransactionKind.expense,
          categoryId: 'expense_transport',
        ),
      );
      expect(categoryResults, hasLength(2));
      expect(
        categoryResults.map((item) => item.amountMinor),
        containsAll([250, 500]),
      );

      final boundedResults = await transactionRepository.searchTransactions(
        TransactionHistoryFilter(
          kind: TransactionKind.expense,
          currencyCode: 'IRR',
          fromDate: DateTime(2026, 12, 3),
          toDate: DateTime(2026, 12, 4),
          minimumAmountMinor: 250,
          maximumAmountMinor: 500,
        ),
      );
      expect(boundedResults, hasLength(2));
      expect(
        boundedResults.map((item) => item.amountMinor),
        containsAll([250, 500]),
      );
    },
  );

  test('search validates bounds and paginates deterministically', () async {
    final create = CreateFinancialTransaction(transactionRepository);
    for (var index = 0; index < 3; index++) {
      await create(
        kind: TransactionKind.expense,
        accountId: accountId,
        categoryId: 'expense_food',
        amountMinor: 10 + index,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 1, 10 + index),
      );
    }

    final firstPage = await transactionRepository.searchTransactions(
      const TransactionHistoryFilter(limit: 2),
    );
    final secondPage = await transactionRepository.searchTransactions(
      const TransactionHistoryFilter(limit: 2, offset: 2),
    );
    expect(firstPage, hasLength(2));
    expect(secondPage, hasLength(1));
    expect(
      firstPage
          .map((item) => item.id)
          .toSet()
          .intersection(secondPage.map((item) => item.id).toSet()),
      isEmpty,
    );
    await expectLater(
      transactionRepository.searchTransactions(
        const TransactionHistoryFilter(minimumAmountMinor: 0),
      ),
      throwsArgumentError,
    );
    await expectLater(
      transactionRepository.searchTransactions(
        TransactionHistoryFilter(
          minimumAmountMinor: 20,
          maximumAmountMinor: 10,
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      transactionRepository.searchTransactions(
        TransactionHistoryFilter(
          fromDate: DateTime(2026, 12, 2),
          toDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );
  });
}

Future<void> _insertCashFlowRow({
  required String id,
  required String type,
  required int amount,
  required String currency,
  required String localDate,
  String status = 'posted',
  String? timestamp,
  List<TransactionSplit> splits = const [],
}) async {
  final database = await DatabaseHelper.instance.db;
  final occurredAt = timestamp ?? '${localDate}T12:00:00.000Z';
  await database.insert(TransactionTable.tableName, {
    TransactionTable.id: id,
    TransactionTable.transactionType: type,
    TransactionTable.status: status,
    TransactionTable.occurredAtUtc: occurredAt,
    TransactionTable.localDate: localDate,
    TransactionTable.accountId: null,
    TransactionTable.categoryId: null,
    TransactionTable.amountMinor: amount,
    TransactionTable.currencyCode: currency,
    TransactionTable.source: 'manual',
    TransactionTable.createdAt: occurredAt,
    TransactionTable.updatedAt: occurredAt,
  });
  for (var index = 0; index < splits.length; index++) {
    final split = splits[index];
    await database.insert(TransactionSplitTable.tableName, {
      TransactionSplitTable.id: '$id-split-$index',
      TransactionSplitTable.transactionId: id,
      TransactionSplitTable.categoryId: split.categoryId,
      TransactionSplitTable.amountMinor: split.amountMinor,
    });
  }
}
