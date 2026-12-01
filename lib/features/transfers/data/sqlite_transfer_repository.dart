import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../../../core/storage/database/tables/transaction_table.dart';
import '../../../core/storage/database/tables/transfer_table.dart';
import '../domain/transfer.dart';
import '../domain/transfer_failure.dart';
import '../domain/transfer_repository.dart';

class SqliteTransferRepository implements TransferRepository {
  SqliteTransferRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;
  static const Uuid _uuid = Uuid();

  @override
  Future<void> create(Transfer transfer) async {
    final database = await _databaseHelper.db;
    await database.transaction((txn) async {
      final rows = await txn.query(
        AccountTable.tableName,
        columns: [
          AccountTable.id,
          AccountTable.currencyCode,
          AccountTable.isArchived,
        ],
        where: '${AccountTable.id} IN (?, ?)',
        whereArgs: [transfer.sourceAccountId, transfer.destinationAccountId],
      );
      final source = _findAccount(rows, transfer.sourceAccountId);
      final destination = _findAccount(rows, transfer.destinationAccountId);
      if (source == null || source[AccountTable.isArchived] == 1) {
        throw const TransferException(TransferFailure.sourceUnavailable);
      }
      if (destination == null || destination[AccountTable.isArchived] == 1) {
        throw const TransferException(TransferFailure.destinationUnavailable);
      }

      final sourceCurrency = source[AccountTable.currencyCode] as String;
      final destinationCurrency =
          destination[AccountTable.currencyCode] as String;
      if (sourceCurrency != destinationCurrency ||
          sourceCurrency != transfer.currencyCode) {
        throw const TransferException(TransferFailure.currencyMismatch);
      }

      final timestamp = DateTime.now().toUtc().toIso8601String();
      final occurredAtUtc = transfer.occurredAt.toUtc().toIso8601String();
      await txn.insert(TransferTable.tableName, {
        TransferTable.id: transfer.id,
        TransferTable.sourceAccountId: transfer.sourceAccountId,
        TransferTable.destinationAccountId: transfer.destinationAccountId,
        TransferTable.sourceAmountMinor: transfer.amountMinor,
        TransferTable.sourceCurrencyCode: sourceCurrency,
        TransferTable.destinationAmountMinor: transfer.amountMinor,
        TransferTable.destinationCurrencyCode: destinationCurrency,
        TransferTable.occurredAtUtc: occurredAtUtc,
        TransferTable.note: transfer.note,
        TransferTable.createdAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);

      await txn.insert(TransactionTable.tableName, {
        TransactionTable.id: transfer.id,
        TransactionTable.transactionType: 'transfer',
        TransactionTable.status: 'posted',
        TransactionTable.occurredAtUtc: occurredAtUtc,
        TransactionTable.localDate: _dateOnly(transfer.occurredAt),
        TransactionTable.accountId: null,
        TransactionTable.categoryId: null,
        TransactionTable.amountMinor: transfer.amountMinor,
        TransactionTable.currencyCode: sourceCurrency,
        TransactionTable.note: transfer.note,
        TransactionTable.source: 'manual',
        TransactionTable.createdAt: timestamp,
        TransactionTable.updatedAt: timestamp,
        TransactionTable.transferId: transfer.id,
      }, conflictAlgorithm: ConflictAlgorithm.abort);

      await txn.insert(LedgerEntryTable.tableName, {
        LedgerEntryTable.id: _uuid.v4(),
        LedgerEntryTable.transactionId: transfer.id,
        LedgerEntryTable.accountId: transfer.sourceAccountId,
        LedgerEntryTable.entryRole: 'transfer_source',
        LedgerEntryTable.amountMinorSigned: -transfer.amountMinor,
        LedgerEntryTable.currencyCode: sourceCurrency,
        LedgerEntryTable.effectiveAt: occurredAtUtc,
        LedgerEntryTable.createdAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      await txn.insert(LedgerEntryTable.tableName, {
        LedgerEntryTable.id: _uuid.v4(),
        LedgerEntryTable.transactionId: transfer.id,
        LedgerEntryTable.accountId: transfer.destinationAccountId,
        LedgerEntryTable.entryRole: 'transfer_destination',
        LedgerEntryTable.amountMinorSigned: transfer.amountMinor,
        LedgerEntryTable.currencyCode: destinationCurrency,
        LedgerEntryTable.effectiveAt: occurredAtUtc,
        LedgerEntryTable.createdAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    });
  }

  Map<String, Object?>? _findAccount(
    List<Map<String, Object?>> rows,
    String id,
  ) {
    for (final row in rows) {
      if (row[AccountTable.id] == id) return row;
    }
    return null;
  }

  String _dateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
