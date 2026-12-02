import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/ledger_entry_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:personal_financial_app/features/transactions/data/sqlite_transaction_repository.dart';
import 'package:personal_financial_app/features/transactions/domain/correct_financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/create_financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/financial_transaction.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_kind.dart';
import 'package:personal_financial_app/features/transactions/domain/transaction_report.dart';

void main() {
  final helper = DatabaseHelper.instance;
  late SqliteAccountRepository accounts;
  late SqliteTransactionRepository transactions;
  late String accountId;
  late String originalId;

  setUp(() async {
    await helper.initialize(inMemory: true);
    accounts = SqliteAccountRepository(helper);
    transactions = SqliteTransactionRepository(helper);
    await CreateAccount(accounts)(
      name: 'Cash',
      type: AccountType.cash,
      currencyCode: 'IRR',
      openingBalanceMinor: 10000,
      openingBalanceDate: DateTime(2026, 12, 1),
    );
    accountId = (await accounts.getAccounts()).single.id;
    await CreateFinancialTransaction(transactions)(
      kind: TransactionKind.expense,
      accountId: accountId,
      categoryId: 'expense_food',
      amountMinor: 2500,
      currencyCode: 'IRR',
      occurredAt: DateTime(2026, 12, 1, 10),
      payee: 'Old merchant',
    );
    final db = await helper.db;
    final transactionRows = await db.query(TransactionTable.tableName);
    originalId = transactionRows.single[TransactionTable.id]! as String;
  });

  tearDown(() async => helper.close());

  test('corrects a transaction with reversal and linked replacement', () async {
    final original = (await transactions.getTransaction(originalId))!;
    await CorrectFinancialTransaction(transactions)(
      originalTransactionId: originalId,
      original: original,
      accountId: accountId,
      categoryId: 'expense_food',
      amountMinor: 4000,
      currencyCode: 'IRR',
      occurredAt: DateTime(2026, 12, 2, 11),
      payee: 'Correct merchant',
    );

    final db = await helper.db;
    final rows = await db.query(TransactionTable.tableName);
    final old = rows.singleWhere(
      (row) => row[TransactionTable.id] == originalId,
    );
    final corrected = rows.singleWhere(
      (row) => row['correction_of_transaction_id'] == originalId,
    );
    final ledger = await db.query(LedgerEntryTable.tableName);
    expect(old[TransactionTable.status], 'voided');
    expect(corrected[TransactionTable.status], 'posted');
    expect(corrected[TransactionTable.amountMinor], 4000);
    expect((await accounts.getAccounts()).single.currentBalanceMinor, 6000);
    expect(
      ledger.where(
        (entry) =>
            entry[LedgerEntryTable.transactionId] == originalId &&
            entry[LedgerEntryTable.entryRole] == 'correction_reversal',
      ),
      hasLength(1),
    );
    expect(ledger, hasLength(3));
    expect((await transactions.getRecent()).single.amountMinor, 4000);
    final report = await transactions.getReport(
      TransactionReportQuery(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
        granularity: ReportGranularity.daily,
      ),
    );
    expect(report.totalsFor('IRR')!.expenseMinor, 4000);
    expect(report.totalsFor('IRR')!.transactionCount, 1);
  });

  test(
    'failed correction rolls back reversal and retains original posting',
    () async {
      final original = (await transactions.getTransaction(originalId))!;
      final invalid = FinancialTransaction(
        id: 'invalid-correction',
        kind: original.kind,
        accountId: accountId,
        categoryId: 'missing-category',
        amountMinor: 4000,
        currencyCode: 'IRR',
        occurredAt: DateTime(2026, 12, 2),
      );

      await expectLater(
        transactions.correct(originalId, invalid),
        throwsStateError,
      );

      final db = await helper.db;
      final originalRow = (await db.query(
        TransactionTable.tableName,
        where: '${TransactionTable.id} = ?',
        whereArgs: [originalId],
      )).single;
      expect(originalRow[TransactionTable.status], 'posted');
      expect(
        await db.query(
          LedgerEntryTable.tableName,
          where: "${LedgerEntryTable.entryRole} = 'correction_reversal'",
        ),
        isEmpty,
      );
      expect((await accounts.getAccounts()).single.currentBalanceMinor, 7500);
    },
  );
}
