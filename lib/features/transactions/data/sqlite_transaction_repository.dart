import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/category_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../../../core/storage/database/tables/transaction_table.dart';
import '../../../core/storage/database/tables/transaction_split_table.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_kind.dart';
import '../domain/transaction_repository.dart';

class SqliteTransactionRepository implements TransactionRepository {
  SqliteTransactionRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;
  static const Uuid _uuid = Uuid();

  @override
  Future<void> create(FinancialTransaction transaction) async {
    final database = await _databaseHelper.db;
    await database.transaction((txn) async {
      final accountRows = await txn.query(
        AccountTable.tableName,
        columns: [AccountTable.currencyCode, AccountTable.isArchived],
        where: '${AccountTable.id} = ?',
        whereArgs: [transaction.accountId],
        limit: 1,
      );
      if (accountRows.isEmpty ||
          accountRows.single[AccountTable.isArchived] == 1) {
        throw StateError('The selected account does not exist or is archived.');
      }
      if (accountRows.single[AccountTable.currencyCode] !=
          transaction.currencyCode) {
        throw StateError('Transaction currency must match the account.');
      }

      if (transaction.splits.isEmpty) {
        final categoryRows = await txn.query(
          CategoryTable.tableName,
          columns: [CategoryTable.type, CategoryTable.isArchived],
          where: '${CategoryTable.id} = ?',
          whereArgs: [transaction.categoryId],
          limit: 1,
        );
        if (categoryRows.isEmpty ||
            categoryRows.single[CategoryTable.isArchived] == 1 ||
            categoryRows.single[CategoryTable.type] !=
                transaction.kind.storageValue) {
          throw StateError(
            'The selected category is unavailable for this type.',
          );
        }
      } else {
        if (transaction.kind != TransactionKind.expense ||
            transaction.categoryId != null) {
          throw StateError('Only expenses may have category splits.');
        }
        if (transaction.splits.length < 2) {
          throw StateError('A split expense requires at least two categories.');
        }
        var allocated = 0;
        final seenCategories = <String>{};
        for (final split in transaction.splits) {
          if (split.amountMinor <= 0 ||
              split.amountMinor > transaction.amountMinor - allocated ||
              !seenCategories.add(split.categoryId)) {
            throw StateError('Split categories and amounts are invalid.');
          }
          allocated += split.amountMinor;

          final categoryRows = await txn.query(
            CategoryTable.tableName,
            columns: [CategoryTable.type, CategoryTable.isArchived],
            where: '${CategoryTable.id} = ?',
            whereArgs: [split.categoryId],
            limit: 1,
          );
          if (categoryRows.isEmpty ||
              categoryRows.single[CategoryTable.isArchived] == 1 ||
              categoryRows.single[CategoryTable.type] !=
                  TransactionKind.expense.storageValue) {
            throw StateError('A split category is unavailable for expenses.');
          }
        }
        if (allocated != transaction.amountMinor) {
          throw StateError('Split amounts must equal the transaction amount.');
        }
      }

      final timestamp = DateTime.now().toUtc().toIso8601String();
      final occurredAtUtc = transaction.occurredAt.toUtc().toIso8601String();
      await txn.insert(TransactionTable.tableName, {
        TransactionTable.id: transaction.id,
        TransactionTable.transactionType: transaction.kind.storageValue,
        TransactionTable.status: 'posted',
        TransactionTable.occurredAtUtc: occurredAtUtc,
        TransactionTable.localDate: _dateOnly(transaction.occurredAt),
        TransactionTable.accountId: transaction.accountId,
        TransactionTable.categoryId: transaction.categoryId,
        TransactionTable.amountMinor: transaction.amountMinor,
        TransactionTable.currencyCode: transaction.currencyCode,
        TransactionTable.payee: transaction.payee,
        TransactionTable.note: transaction.note,
        TransactionTable.source: 'manual',
        TransactionTable.createdAt: timestamp,
        TransactionTable.updatedAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      for (final split in transaction.splits) {
        await txn.insert(
          TransactionSplitTable.tableName,
          {
            TransactionSplitTable.id: _uuid.v4(),
            TransactionSplitTable.transactionId: transaction.id,
            TransactionSplitTable.categoryId: split.categoryId,
            TransactionSplitTable.amountMinor: split.amountMinor,
          },
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      }
      await txn.insert(LedgerEntryTable.tableName, {
        LedgerEntryTable.id: _uuid.v4(),
        LedgerEntryTable.transactionId: transaction.id,
        LedgerEntryTable.accountId: transaction.accountId,
        LedgerEntryTable.entryRole: transaction.kind.storageValue,
        LedgerEntryTable.amountMinorSigned:
            transaction.amountMinor * transaction.kind.ledgerSign,
        LedgerEntryTable.currencyCode: transaction.currencyCode,
        LedgerEntryTable.effectiveAt: occurredAtUtc,
        LedgerEntryTable.createdAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    });
  }

  @override
  Future<List<TransactionCategory>> getCategories(TransactionKind kind) async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      CategoryTable.tableName,
      where: '${CategoryTable.type} = ? AND ${CategoryTable.isArchived} = 0',
      whereArgs: [kind.storageValue],
      orderBy: '${CategoryTable.nameEn} COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => TransactionCategory(
            id: row[CategoryTable.id]! as String,
            nameFa: row[CategoryTable.nameFa]! as String,
            nameEn: row[CategoryTable.nameEn]! as String,
            kind: row[CategoryTable.type]! as String,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<RecentTransaction>> getRecent({int limit = 5}) async {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Expected a value from 1 to 100.',
      );
    }
    final database = await _databaseHelper.db;
    return _loadTransactions(database, limit);
  }

  @override
  Future<List<RecentTransaction>> getHistory({int limit = 100}) async {
    if (limit < 1 || limit > 500) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Expected a value from 1 to 500.',
      );
    }
    final database = await _databaseHelper.db;
    return _loadTransactions(database, limit);
  }

  @override
  Future<List<MonthlyTransactionTotals>> getMonthlyCashFlow({
    required DateTime now,
  }) async {
    final start = DateTime(now.year, now.month);
    final nextMonth = DateTime(now.year, now.month + 1);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final endExclusive = tomorrow.isBefore(nextMonth) ? tomorrow : nextMonth;
    final database = await _databaseHelper.db;
    final rows = await database.rawQuery(
      '''
      SELECT
        ${TransactionTable.currencyCode} AS currency_code,
        SUM(CASE WHEN ${TransactionTable.transactionType} = 'income'
          THEN ${TransactionTable.amountMinor} ELSE 0 END) AS income_minor,
        SUM(CASE WHEN ${TransactionTable.transactionType} = 'expense'
          THEN ${TransactionTable.amountMinor} ELSE 0 END) AS expense_minor
      FROM ${TransactionTable.tableName}
      WHERE ${TransactionTable.status} = 'posted'
        AND ${TransactionTable.transactionType} IN ('income', 'expense')
        AND ${TransactionTable.localDate} >= ?
        AND ${TransactionTable.localDate} < ?
      GROUP BY ${TransactionTable.currencyCode}
      ORDER BY ${TransactionTable.currencyCode}
      ''',
      [_dateOnly(start), _dateOnly(endExclusive)],
    );
    return rows
        .map(
          (row) => MonthlyTransactionTotals(
            currencyCode: row['currency_code']! as String,
            incomeMinor: row['income_minor']! as int,
            expenseMinor: row['expense_minor']! as int,
          ),
        )
        .toList(growable: false);
  }

  Future<List<RecentTransaction>> _loadTransactions(
    Database database,
    int limit,
  ) async {
    final rows = await database.rawQuery(
      '''
      SELECT
        transactions.${TransactionTable.id},
        transactions.${TransactionTable.transactionType},
        transactions.${TransactionTable.amountMinor},
        transactions.${TransactionTable.currencyCode},
        transactions.${TransactionTable.occurredAtUtc},
        accounts.${AccountTable.name} AS account_name,
        categories.${CategoryTable.nameFa} AS category_name_fa,
        categories.${CategoryTable.nameEn} AS category_name_en,
        CASE WHEN COUNT(splits.${TransactionSplitTable.id}) > 1
          THEN 1 ELSE 0 END AS is_split
      FROM ${TransactionTable.tableName} AS transactions
      JOIN ${AccountTable.tableName} AS accounts
        ON accounts.${AccountTable.id} = transactions.${TransactionTable.accountId}
      LEFT JOIN ${CategoryTable.tableName} AS categories
        ON categories.${CategoryTable.id} = transactions.${TransactionTable.categoryId}
      LEFT JOIN ${TransactionSplitTable.tableName} AS splits
        ON splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
      WHERE transactions.${TransactionTable.status} = 'posted'
        AND transactions.${TransactionTable.transactionType} IN ('income', 'expense')
      GROUP BY transactions.${TransactionTable.id}
      ORDER BY transactions.${TransactionTable.occurredAtUtc} DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows
        .map(
          (row) => RecentTransaction(
            id: row[TransactionTable.id]! as String,
            kind: row[TransactionTable.transactionType] == 'income'
                ? TransactionKind.income
                : TransactionKind.expense,
            amountMinor: row[TransactionTable.amountMinor]! as int,
            currencyCode: row[TransactionTable.currencyCode]! as String,
            accountName: row['account_name']! as String,
            categoryNameFa: row['category_name_fa'] as String? ?? '',
            categoryNameEn: row['category_name_en'] as String? ?? '',
            occurredAt: DateTime.parse(
              row[TransactionTable.occurredAtUtc]! as String,
            ),
            isSplit: row['is_split'] == 1,
          ),
        )
        .toList(growable: false);
  }

  String _dateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
