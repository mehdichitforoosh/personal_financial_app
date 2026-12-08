import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/category_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../../../core/storage/database/tables/transaction_table.dart';
import '../../../core/storage/database/tables/transaction_split_table.dart';
import '../../../core/storage/database/tables/transfer_table.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_kind.dart';
import '../domain/transaction_report.dart';
import '../domain/transaction_repository.dart';

class SqliteTransactionRepository implements TransactionRepository {
  SqliteTransactionRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;
  static const Uuid _uuid = Uuid();

  @override
  Future<void> create(FinancialTransaction transaction) async {
    final database = await _databaseHelper.db;
    await database.transaction((txn) => _validateAndInsert(txn, transaction));
  }

  @override
  Future<FinancialTransaction?> getTransaction(String id) async {
    final database = await _databaseHelper.db;
    final rows = await database.query(
      TransactionTable.tableName,
      where: '${TransactionTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty ||
        rows.single[TransactionTable.transactionType] == 'transfer') {
      return null;
    }
    final row = rows.single;
    final splitRows = await database.query(
      TransactionSplitTable.tableName,
      where: '${TransactionSplitTable.transactionId} = ?',
      whereArgs: [id],
      orderBy: TransactionSplitTable.id,
    );
    return FinancialTransaction(
      id: id,
      kind: row[TransactionTable.transactionType] == 'income'
          ? TransactionKind.income
          : TransactionKind.expense,
      accountId: row[TransactionTable.accountId]! as String,
      categoryId: row[TransactionTable.categoryId] as String?,
      amountMinor: row[TransactionTable.amountMinor]! as int,
      currencyCode: row[TransactionTable.currencyCode]! as String,
      occurredAt: DateTime.parse(
        row[TransactionTable.occurredAtUtc]! as String,
      ),
      payee: row[TransactionTable.payee] as String?,
      note: row[TransactionTable.note] as String?,
      splits: splitRows
          .map(
            (split) => TransactionSplit(
              categoryId: split[TransactionSplitTable.categoryId]! as String,
              amountMinor: split[TransactionSplitTable.amountMinor]! as int,
            ),
          )
          .toList(growable: false),
      correctionOfTransactionId: row['correction_of_transaction_id'] as String?,
    );
  }

  @override
  Future<void> correct(
    String originalTransactionId,
    FinancialTransaction correction,
  ) async {
    if (originalTransactionId.isEmpty ||
        correction.id == originalTransactionId) {
      throw ArgumentError('The correction request is invalid.');
    }
    final database = await _databaseHelper.db;
    await database.transaction((txn) async {
      final originals = await txn.query(
        TransactionTable.tableName,
        columns: [TransactionTable.transactionType, TransactionTable.status],
        where: '${TransactionTable.id} = ?',
        whereArgs: [originalTransactionId],
        limit: 1,
      );
      if (originals.isEmpty ||
          originals.single[TransactionTable.status] != 'posted' ||
          originals.single[TransactionTable.transactionType] == 'transfer' ||
          originals.single[TransactionTable.transactionType] !=
              correction.kind.storageValue) {
        throw StateError(
          'Only a posted transaction of the same type can be corrected.',
        );
      }

      final timestamp = DateTime.now().toUtc().toIso8601String();
      final originalEntries = await txn.query(
        LedgerEntryTable.tableName,
        where: '${LedgerEntryTable.transactionId} = ?',
        whereArgs: [originalTransactionId],
      );
      if (originalEntries.isEmpty) {
        throw StateError('The posted transaction has no ledger movement.');
      }
      for (final entry in originalEntries) {
        final amount = entry[LedgerEntryTable.amountMinorSigned]! as int;
        await txn.insert(LedgerEntryTable.tableName, {
          LedgerEntryTable.id: _uuid.v4(),
          LedgerEntryTable.transactionId: originalTransactionId,
          LedgerEntryTable.accountId: entry[LedgerEntryTable.accountId],
          LedgerEntryTable.entryRole: 'correction_reversal',
          LedgerEntryTable.amountMinorSigned: -amount,
          LedgerEntryTable.currencyCode: entry[LedgerEntryTable.currencyCode],
          LedgerEntryTable.effectiveAt: timestamp,
          LedgerEntryTable.createdAt: timestamp,
        }, conflictAlgorithm: ConflictAlgorithm.abort);
      }
      await txn.update(
        TransactionTable.tableName,
        {
          TransactionTable.status: 'voided',
          TransactionTable.updatedAt: timestamp,
        },
        where: '${TransactionTable.id} = ? AND ${TransactionTable.status} = ?',
        whereArgs: [originalTransactionId, 'posted'],
      );
      await _validateAndInsert(
        txn,
        correction,
        correctionOfTransactionId: originalTransactionId,
      );
    });
  }

  Future<void> _validateAndInsert(
    Transaction txn,
    FinancialTransaction transaction, {
    String? correctionOfTransactionId,
  }) async {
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
        throw StateError('The selected category is unavailable for this type.');
      }
    } else {
      if (transaction.kind != TransactionKind.expense ||
          transaction.categoryId != null ||
          transaction.splits.length < 2) {
        throw StateError(
          'Only expenses with multiple categories may be split.',
        );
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
      'correction_of_transaction_id': correctionOfTransactionId,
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
  Future<List<RecentTransaction>> searchTransactions(
    TransactionHistoryFilter filter,
  ) async {
    if (filter.limit < 1 ||
        filter.limit > 500 ||
        filter.offset < 0 ||
        (filter.minimumAmountMinor != null && filter.minimumAmountMinor! < 1) ||
        (filter.maximumAmountMinor != null && filter.maximumAmountMinor! < 1) ||
        (filter.minimumAmountMinor != null &&
            filter.maximumAmountMinor != null &&
            filter.minimumAmountMinor! > filter.maximumAmountMinor!) ||
        ((filter.minimumAmountMinor != null ||
                filter.maximumAmountMinor != null) &&
            (filter.currencyCode == null || filter.currencyCode!.isEmpty)) ||
        (filter.fromDate != null &&
            filter.toDate != null &&
            _dateOnly(filter.fromDate!).compareTo(_dateOnly(filter.toDate!)) >
                0)) {
      throw ArgumentError.value(
        filter,
        'filter',
        'Invalid transaction filter.',
      );
    }

    final conditions = <String>[
      "transactions.${TransactionTable.status} = 'posted'",
      "transactions.${TransactionTable.transactionType} IN ('income', 'expense', 'transfer')",
    ];
    final args = <Object?>[];

    if (filter.kind != null) {
      conditions.add('transactions.${TransactionTable.transactionType} = ?');
      args.add(filter.kind!.storageValue);
    }
    if (filter.accountId != null) {
      conditions.add('''
        (
          transactions.${TransactionTable.accountId} = ?
          OR transfers.${TransferTable.sourceAccountId} = ?
          OR transfers.${TransferTable.destinationAccountId} = ?
        )
      ''');
      args.addAll([filter.accountId, filter.accountId, filter.accountId]);
    }
    if (filter.currencyCode != null) {
      conditions.add('transactions.${TransactionTable.currencyCode} = ?');
      args.add(filter.currencyCode);
    }
    if (filter.categoryId != null) {
      conditions.add('''
        (transactions.${TransactionTable.categoryId} = ?
          OR EXISTS (
            SELECT 1 FROM ${TransactionSplitTable.tableName} AS category_splits
            WHERE category_splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
              AND category_splits.${TransactionSplitTable.categoryId} = ?
          ))
      ''');
      args
        ..add(filter.categoryId)
        ..add(filter.categoryId);
    }
    if (filter.fromDate != null) {
      conditions.add('transactions.${TransactionTable.localDate} >= ?');
      args.add(_dateOnly(filter.fromDate!));
    }
    if (filter.toDate != null) {
      conditions.add('transactions.${TransactionTable.localDate} <= ?');
      args.add(_dateOnly(filter.toDate!));
    }
    if (filter.minimumAmountMinor != null) {
      conditions.add('transactions.${TransactionTable.amountMinor} >= ?');
      args.add(filter.minimumAmountMinor);
    }
    if (filter.maximumAmountMinor != null) {
      conditions.add('transactions.${TransactionTable.amountMinor} <= ?');
      args.add(filter.maximumAmountMinor);
    }
    final query = filter.query?.trim();
    if (query != null && query.isNotEmpty) {
      final pattern = '%${_escapeLike(query)}%';
      conditions.add('''
        (
          transactions.${TransactionTable.payee} LIKE ? ESCAPE '\\'
          OR transactions.${TransactionTable.note} LIKE ? ESCAPE '\\'
          OR categories.${CategoryTable.nameEn} LIKE ? ESCAPE '\\'
          OR categories.${CategoryTable.nameFa} LIKE ? ESCAPE '\\'
          OR EXISTS (
            SELECT 1
            FROM ${TransactionSplitTable.tableName} AS searched_splits
            JOIN ${CategoryTable.tableName} AS searched_categories
              ON searched_categories.${CategoryTable.id} = searched_splits.${TransactionSplitTable.categoryId}
            WHERE searched_splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
              AND (
                searched_categories.${CategoryTable.nameEn} LIKE ? ESCAPE '\\'
                OR searched_categories.${CategoryTable.nameFa} LIKE ? ESCAPE '\\'
              )
          )
        )
      ''');
      args.addAll([pattern, pattern, pattern, pattern, pattern, pattern]);
    }

    args
      ..add(filter.limit)
      ..add(filter.offset);
    final database = await _databaseHelper.db;
    final rows = await database.rawQuery('''
      SELECT
        transactions.${TransactionTable.id},
        transactions.${TransactionTable.transactionType},
        transactions.${TransactionTable.amountMinor},
        transactions.${TransactionTable.currencyCode},
        transactions.${TransactionTable.occurredAtUtc},
        accounts.${AccountTable.name} AS account_name,
        categories.${CategoryTable.nameFa} AS category_name_fa,
        categories.${CategoryTable.nameEn} AS category_name_en,
        dest_account.${AccountTable.name} AS other_account_name,
        CASE WHEN COUNT(splits.${TransactionSplitTable.id}) > 1
          THEN 1 ELSE 0 END AS is_split
      FROM ${TransactionTable.tableName} AS transactions
      LEFT JOIN ${TransferTable.tableName} AS transfers
        ON transfers.${TransferTable.id} = transactions.${TransactionTable.transferId}
      JOIN ${AccountTable.tableName} AS accounts
        ON accounts.${AccountTable.id} = COALESCE(
          transactions.${TransactionTable.accountId},
          transfers.${TransferTable.sourceAccountId}
        )
      LEFT JOIN ${CategoryTable.tableName} AS categories
        ON categories.${CategoryTable.id} = transactions.${TransactionTable.categoryId}
      LEFT JOIN ${TransactionSplitTable.tableName} AS splits
        ON splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
      LEFT JOIN ${AccountTable.tableName} AS dest_account
        ON dest_account.${AccountTable.id} = transfers.${TransferTable.destinationAccountId}
      WHERE ${conditions.join(' AND ')}
      GROUP BY transactions.${TransactionTable.id}
      ORDER BY transactions.${TransactionTable.localDate} DESC,
        transactions.${TransactionTable.occurredAtUtc} DESC,
        transactions.${TransactionTable.id} DESC
      LIMIT ? OFFSET ?
      ''', args);
    return rows.map(_recentTransactionFromRow).toList(growable: false);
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

  @override
  Future<TransactionReport> getReport(TransactionReportQuery query) async {
    final startDate = DateTime(
      query.startDate.year,
      query.startDate.month,
      query.startDate.day,
    );
    final endDate = DateTime(
      query.endDate.year,
      query.endDate.month,
      query.endDate.day,
    );
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('The report end date must not precede its start.');
    }

    final endExclusive = endDate.add(const Duration(days: 1));
    final startText = _dateOnly(startDate);
    final endText = _dateOnly(endExclusive);
    final database = await _databaseHelper.db;
    final totalsRows = await database.rawQuery(
      '''
      SELECT
        ${TransactionTable.currencyCode} AS currency_code,
        SUM(CASE WHEN ${TransactionTable.transactionType} = 'income'
          THEN ${TransactionTable.amountMinor} ELSE 0 END) AS income_minor,
        SUM(CASE WHEN ${TransactionTable.transactionType} = 'expense'
          THEN ${TransactionTable.amountMinor} ELSE 0 END) AS expense_minor,
        COUNT(*) AS transaction_count
      FROM ${TransactionTable.tableName}
      WHERE ${TransactionTable.status} = 'posted'
        AND ${TransactionTable.transactionType} IN ('income', 'expense')
        AND ${TransactionTable.localDate} >= ?
        AND ${TransactionTable.localDate} < ?
      GROUP BY ${TransactionTable.currencyCode}
      ORDER BY ${TransactionTable.currencyCode}
      ''',
      [startText, endText],
    );
    final bucketExpression = switch (query.granularity) {
      ReportGranularity.daily => TransactionTable.localDate,
      ReportGranularity.weekly =>
        "date(${TransactionTable.localDate}, '-' || "
            "((CAST(strftime('%w', ${TransactionTable.localDate}) AS INTEGER) + 6) % 7) || ' days')",
      ReportGranularity.monthly =>
        "strftime('%Y-%m-01', ${TransactionTable.localDate})",
      ReportGranularity.yearly =>
        "strftime('%Y-01-01', ${TransactionTable.localDate})",
    };
    final periodRows = await database.rawQuery(
      '''
      SELECT
        $bucketExpression AS period_start,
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
      GROUP BY period_start, ${TransactionTable.currencyCode}
      ORDER BY period_start, ${TransactionTable.currencyCode}
      ''',
      [startText, endText],
    );
    final categoryRows = await database.rawQuery(
      '''
      SELECT
        categories.${CategoryTable.id} AS category_id,
        categories.${CategoryTable.nameFa} AS category_name_fa,
        categories.${CategoryTable.nameEn} AS category_name_en,
        transactions.${TransactionTable.currencyCode} AS currency_code,
        SUM(CASE
          WHEN splits.${TransactionSplitTable.id} IS NULL
            THEN transactions.${TransactionTable.amountMinor}
          ELSE splits.${TransactionSplitTable.amountMinor}
        END) AS amount_minor
      FROM ${TransactionTable.tableName} AS transactions
      LEFT JOIN ${TransactionSplitTable.tableName} AS splits
        ON splits.${TransactionSplitTable.transactionId} =
          transactions.${TransactionTable.id}
      JOIN ${CategoryTable.tableName} AS categories
        ON categories.${CategoryTable.id} = COALESCE(
          splits.${TransactionSplitTable.categoryId},
          transactions.${TransactionTable.categoryId}
        )
      WHERE transactions.${TransactionTable.status} = 'posted'
        AND transactions.${TransactionTable.transactionType} = 'expense'
        AND transactions.${TransactionTable.localDate} >= ?
        AND transactions.${TransactionTable.localDate} < ?
      GROUP BY categories.${CategoryTable.id},
        transactions.${TransactionTable.currencyCode}
      ORDER BY amount_minor DESC, categories.${CategoryTable.nameEn} COLLATE NOCASE
      ''',
      [startText, endText],
    );

    final totals = totalsRows
        .map(
          (row) => ReportCurrencyTotals(
            currencyCode: row['currency_code']! as String,
            incomeMinor: row['income_minor']! as int,
            expenseMinor: row['expense_minor']! as int,
            transactionCount: row['transaction_count']! as int,
          ),
        )
        .toList(growable: false);
    final periodTotals = periodRows
        .map(
          (row) => ReportPeriodTotals(
            periodStart: DateTime.parse(row['period_start']! as String),
            currencyCode: row['currency_code']! as String,
            incomeMinor: row['income_minor']! as int,
            expenseMinor: row['expense_minor']! as int,
          ),
        )
        .toList(growable: false);
    final periodMap = {
      for (final period in periodTotals)
        '${period.currencyCode}:${_dateOnly(period.periodStart)}': period,
    };
    final completePeriods = <ReportPeriodTotals>[];
    for (final total in totals) {
      var period = _reportPeriodStart(startDate, query.granularity);
      final lastPeriod = _reportPeriodStart(endDate, query.granularity);
      while (!period.isAfter(lastPeriod)) {
        completePeriods.add(
          periodMap['${total.currencyCode}:${_dateOnly(period)}'] ??
              ReportPeriodTotals(
                periodStart: period,
                currencyCode: total.currencyCode,
                incomeMinor: 0,
                expenseMinor: 0,
              ),
        );
        period = _nextReportPeriod(period, query.granularity);
      }
    }

    return TransactionReport(
      totals: totals,
      periods: completePeriods,
      expensesByCategory: categoryRows
          .map(
            (row) => ReportCategoryExpense(
              categoryId: row['category_id']! as String,
              categoryNameFa: row['category_name_fa']! as String,
              categoryNameEn: row['category_name_en']! as String,
              currencyCode: row['currency_code']! as String,
              amountMinor: row['amount_minor']! as int,
            ),
          )
          .toList(growable: false),
    );
  }

  DateTime _reportPeriodStart(DateTime date, ReportGranularity granularity) {
    final day = DateTime(date.year, date.month, date.day);
    return switch (granularity) {
      ReportGranularity.daily => day,
      ReportGranularity.weekly => day.subtract(
        Duration(days: day.weekday - DateTime.monday),
      ),
      ReportGranularity.monthly => DateTime(day.year, day.month),
      ReportGranularity.yearly => DateTime(day.year),
    };
  }

  DateTime _nextReportPeriod(DateTime date, ReportGranularity granularity) =>
      switch (granularity) {
        ReportGranularity.daily => date.add(const Duration(days: 1)),
        ReportGranularity.weekly => date.add(const Duration(days: 7)),
        ReportGranularity.monthly => DateTime(date.year, date.month + 1),
        ReportGranularity.yearly => DateTime(date.year + 1),
      };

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
        dest_account.${AccountTable.name} AS other_account_name,
        CASE WHEN COUNT(splits.${TransactionSplitTable.id}) > 1
          THEN 1 ELSE 0 END AS is_split
      FROM ${TransactionTable.tableName} AS transactions
      LEFT JOIN ${TransferTable.tableName} AS transfers
        ON transfers.${TransferTable.id} = transactions.${TransactionTable.transferId}
      JOIN ${AccountTable.tableName} AS accounts
        ON accounts.${AccountTable.id} = COALESCE(
          transactions.${TransactionTable.accountId},
          transfers.${TransferTable.sourceAccountId}
        )
      LEFT JOIN ${CategoryTable.tableName} AS categories
        ON categories.${CategoryTable.id} = transactions.${TransactionTable.categoryId}
      LEFT JOIN ${TransactionSplitTable.tableName} AS splits
        ON splits.${TransactionSplitTable.transactionId} = transactions.${TransactionTable.id}
      LEFT JOIN ${AccountTable.tableName} AS dest_account
        ON dest_account.${AccountTable.id} = transfers.${TransferTable.destinationAccountId}
      WHERE transactions.${TransactionTable.status} = 'posted'
        AND transactions.${TransactionTable.transactionType} IN ('income', 'expense', 'transfer')
      GROUP BY transactions.${TransactionTable.id}
      ORDER BY transactions.${TransactionTable.occurredAtUtc} DESC
      LIMIT ?
      ''',
      [limit],
    );

    return rows.map(_recentTransactionFromRow).toList(growable: false);
  }

  RecentTransaction _recentTransactionFromRow(Map<String, Object?> row) {
    final typeStr = row[TransactionTable.transactionType] as String;
    final kind = switch (typeStr) {
      'income' => TransactionKind.income,
      'expense' => TransactionKind.expense,
      'transfer' => TransactionKind.transfer,
      _ => throw StateError('Unsupported transaction type: $typeStr'),
    };
    return RecentTransaction(
      id: row[TransactionTable.id]! as String,
      kind: kind,
      amountMinor: row[TransactionTable.amountMinor]! as int,
      currencyCode: row[TransactionTable.currencyCode]! as String,
      accountName: row['account_name']! as String,
      categoryNameFa: row['category_name_fa'] as String? ?? '',
      categoryNameEn: row['category_name_en'] as String? ?? '',
      occurredAt: DateTime.parse(
        row[TransactionTable.occurredAtUtc]! as String,
      ),
      isSplit: row['is_split'] == 1,
      otherAccountName: row['other_account_name'] as String?,
    );
  }

  String _escapeLike(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll('%', r'\%')
      .replaceAll('_', r'\_');

  String _dateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
