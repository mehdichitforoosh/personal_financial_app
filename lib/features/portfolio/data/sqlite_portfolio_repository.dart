import 'package:sqflite/sqflite.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/account_table.dart';
import '../../../core/storage/database/tables/ledger_entry_table.dart';
import '../../../core/storage/database/tables/portfolio_table.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

class SqlitePortfolioRepository implements PortfolioRepository {
  SqlitePortfolioRepository(this._databaseHelper);
  final DatabaseHelper _databaseHelper;

  @override
  Future<List<Asset>> getAssets({bool includeArchived = false}) async {
    final db = await _databaseHelper.db;
    final rows = await db.query(
      AssetTable.tableName,
      where: includeArchived ? null : '${AssetTable.isArchived} = 0',
      orderBy: '${AssetTable.name} COLLATE NOCASE',
    );
    return Future.wait(rows.map((row) => _loadAsset(db, row)));
  }

  @override
  Future<Asset?> getAsset(String id, {DateTime? asOfDate}) async {
    final db = await _databaseHelper.db;
    final rows = await db.query(
      AssetTable.tableName,
      where: '${AssetTable.id} = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _loadAsset(db, rows.single, asOfDate: asOfDate);
  }

  Future<Asset> _loadAsset(
    DatabaseExecutor db,
    Map<String, Object?> row, {
    DateTime? asOfDate,
  }) async {
    final id = row[AssetTable.id]! as String;
    final holdingRows = await db.query(
      HoldingTable.tableName,
      where: '${HoldingTable.assetId} = ?',
      whereArgs: [id],
      orderBy: HoldingTable.createdAt,
    );
    final valuationRows = await db.query(
      AssetValuationTable.tableName,
      where: asOfDate == null
          ? '${AssetValuationTable.assetId} = ?'
          : '${AssetValuationTable.assetId} = ? AND ${AssetValuationTable.valuationDate} <= ?',
      whereArgs: [id, if (asOfDate != null) _dateOnly(asOfDate)],
      orderBy:
          '${AssetValuationTable.valuationDate} DESC, ${AssetValuationTable.createdAt} DESC, ${AssetValuationTable.id} DESC',
    );
    final valuations = valuationRows.map(_valuationFromRow).toList();
    return Asset(
      id: id,
      name: row[AssetTable.name]! as String,
      assetClass: AssetClass.fromStorage(row[AssetTable.assetClass]! as String),
      quantityUnit: row[AssetTable.quantityUnit]! as String,
      valuationCurrencyCode: row[AssetTable.valuationCurrencyCode]! as String,
      isArchived: row[AssetTable.isArchived] == 1,
      createdAt: DateTime.parse(row[AssetTable.createdAt]! as String),
      updatedAt: DateTime.parse(row[AssetTable.updatedAt]! as String),
      holdings: holdingRows.map(_holdingFromRow).toList(growable: false),
      valuations: valuations,
      latestValuation: valuations.isEmpty ? null : valuations.first,
    );
  }

  @override
  Future<void> createAsset(
    Asset asset, {
    Holding? initialHolding,
    AssetValuation? initialValuation,
  }) async {
    if (asset.name.trim().isEmpty || asset.quantityUnit.trim().isEmpty) {
      throw ArgumentError('Asset name and quantity unit are required.');
    }
    if (initialHolding != null && initialHolding.assetId != asset.id ||
        initialValuation != null && initialValuation.assetId != asset.id) {
      throw ArgumentError(
        'Related portfolio records must reference the asset.',
      );
    }
    final db = await _databaseHelper.db;
    await db.transaction((txn) async {
      await txn.insert(AssetTable.tableName, {
        AssetTable.id: asset.id,
        AssetTable.name: asset.name.trim(),
        AssetTable.assetClass: asset.assetClass.storageValue,
        AssetTable.quantityUnit: asset.quantityUnit.trim(),
        AssetTable.valuationCurrencyCode: asset.valuationCurrencyCode,
        AssetTable.createdAt: asset.createdAt.toUtc().toIso8601String(),
        AssetTable.updatedAt: asset.updatedAt.toUtc().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      if (initialValuation != null &&
          initialValuation.currencyCode != asset.valuationCurrencyCode) {
        throw ArgumentError(
          'Valuation currency must match the asset currency.',
        );
      }
      if (initialHolding != null) {
        await _insertHolding(txn, initialHolding);
      }
      if (initialValuation != null) {
        await _insertValuation(txn, initialValuation);
      }
    });
  }

  @override
  Future<void> updateAssetName(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Asset name is required.');
    final db = await _databaseHelper.db;
    final count = await db.update(
      AssetTable.tableName,
      {
        AssetTable.name: trimmed,
        AssetTable.updatedAt: DateTime.now().toUtc().toIso8601String(),
      },
      where: '${AssetTable.id} = ? AND ${AssetTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (count != 1) throw StateError('Asset does not exist or is archived.');
  }

  @override
  Future<void> archiveAsset(String id) async {
    final db = await _databaseHelper.db;
    final count = await db.update(
      AssetTable.tableName,
      {
        AssetTable.isArchived: 1,
        AssetTable.updatedAt: DateTime.now().toUtc().toIso8601String(),
      },
      where: '${AssetTable.id} = ? AND ${AssetTable.isArchived} = 0',
      whereArgs: [id],
    );
    if (count != 1) throw StateError('Asset does not exist or is archived.');
  }

  @override
  Future<void> saveHolding(Holding holding) async {
    _validateHolding(holding);
    final db = await _databaseHelper.db;
    await db.transaction((txn) async {
      final assets = await txn.query(
        AssetTable.tableName,
        columns: [AssetTable.isArchived],
        where: '${AssetTable.id} = ?',
        whereArgs: [holding.assetId],
        limit: 1,
      );
      if (assets.isEmpty || assets.single[AssetTable.isArchived] == 1) {
        throw StateError('Asset does not exist or is archived.');
      }
      final exists = await txn.query(
        HoldingTable.tableName,
        columns: [HoldingTable.id],
        where: '${HoldingTable.id} = ? AND ${HoldingTable.assetId} = ?',
        whereArgs: [holding.id, holding.assetId],
        limit: 1,
      );
      if (exists.isEmpty) {
        await _insertHolding(txn, holding);
      } else {
        await txn.update(
          HoldingTable.tableName,
          _holdingValues(holding, includeCreated: false),
          where: '${HoldingTable.id} = ?',
          whereArgs: [holding.id],
        );
      }
    });
  }

  @override
  Future<void> saveValuation(AssetValuation valuation) async {
    if (valuation.totalValueMinor <= 0) {
      throw ArgumentError('Valuation must be positive.');
    }
    final db = await _databaseHelper.db;
    await db.transaction((txn) async {
      final assets = await txn.query(
        AssetTable.tableName,
        columns: [AssetTable.isArchived, AssetTable.valuationCurrencyCode],
        where: '${AssetTable.id} = ?',
        whereArgs: [valuation.assetId],
        limit: 1,
      );
      if (assets.isEmpty || assets.single[AssetTable.isArchived] == 1) {
        throw StateError('Asset does not exist or is archived.');
      }
      if (assets.single[AssetTable.valuationCurrencyCode] !=
          valuation.currencyCode) {
        throw StateError('Valuation currency must match the asset currency.');
      }
      await _insertValuation(txn, valuation);
    });
  }

  @override
  Future<PortfolioSummary> getSummary({DateTime? asOfDate}) async {
    final date = asOfDate ?? DateTime.now();
    final db = await _databaseHelper.db;
    final grouped = <String, _Total>{};
    final assets = await db.query(
      AssetTable.tableName,
      columns: [AssetTable.id],
      where: '${AssetTable.isArchived} = 0',
    );
    for (final row in assets) {
      final asset = await getAsset(
        row[AssetTable.id]! as String,
        asOfDate: date,
      );
      final valuation = asset?.latestValuation;
      if (valuation == null) continue;
      final total = grouped.putIfAbsent(valuation.currencyCode, _Total.new);
      total.assets += BigInt.from(valuation.totalValueMinor);
    }

    final accounts = await db.query(
      AccountTable.tableName,
      columns: [
        AccountTable.id,
        AccountTable.currencyCode,
        AccountTable.openingBalanceMinor,
        AccountTable.openingBalanceDate,
      ],
      where: '${AccountTable.isArchived} = 0',
    );
    final exclusiveDate = _dateOnly(date.add(const Duration(days: 1)));
    final summaryDate = _dateOnly(date);
    for (final account in accounts) {
      final currency = account[AccountTable.currencyCode]! as String;
      final openingDate = account[AccountTable.openingBalanceDate]! as String;
      if (openingDate.substring(0, 10).compareTo(summaryDate) > 0) continue;
      var balance = BigInt.from(
        account[AccountTable.openingBalanceMinor]! as int,
      );
      final entries = await db.query(
        LedgerEntryTable.tableName,
        columns: [LedgerEntryTable.amountMinorSigned],
        where:
            '${LedgerEntryTable.accountId} = ? AND ${LedgerEntryTable.effectiveAt} >= ? AND ${LedgerEntryTable.effectiveAt} < ? AND ${LedgerEntryTable.currencyCode} = ?',
        whereArgs: [
          account[AccountTable.id],
          openingDate.substring(0, 10),
          exclusiveDate,
          currency,
        ],
      );
      for (final entry in entries) {
        balance += BigInt.from(
          entry[LedgerEntryTable.amountMinorSigned]! as int,
        );
      }
      grouped.putIfAbsent(currency, _Total.new).cash += balance;
    }

    final totals = grouped.entries.map((entry) {
      final assetsMinor = entry.value.assets;
      final cashMinor = entry.value.cash;
      return CurrencyAssetTotal(
        currencyCode: entry.key,
        totalMinor: assetsMinor + cashMinor,
        assetValuationMinor: assetsMinor,
        cashBalanceMinor: cashMinor,
      );
    }).toList()..sort((a, b) => a.currencyCode.compareTo(b.currencyCode));
    return PortfolioSummary(asOfDate: date, currencyTotals: totals);
  }

  Future<void> _insertHolding(DatabaseExecutor txn, Holding holding) async {
    _validateHolding(holding);
    await txn.insert(
      HoldingTable.tableName,
      _holdingValues(holding, includeCreated: true),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Map<String, Object?> _holdingValues(
    Holding holding, {
    required bool includeCreated,
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    return {
      HoldingTable.id: holding.id,
      HoldingTable.assetId: holding.assetId,
      HoldingTable.quantityValue: holding.quantityValue,
      HoldingTable.quantityScale: holding.quantityScale,
      HoldingTable.acquisitionCostMinor: holding.acquisitionCostMinor,
      HoldingTable.costCurrencyCode: holding.costCurrencyCode,
      HoldingTable.acquiredAt: holding.acquiredAt?.toIso8601String(),
      HoldingTable.notes: holding.notes,
      if (includeCreated) HoldingTable.createdAt: now,
      HoldingTable.updatedAt: now,
    };
  }

  void _validateHolding(Holding holding) {
    if (holding.quantityValue <= 0 ||
        holding.quantityScale < 0 ||
        holding.quantityScale > 6 ||
        (holding.acquisitionCostMinor == null) !=
            (holding.costCurrencyCode == null) ||
        (holding.acquisitionCostMinor != null &&
            holding.acquisitionCostMinor! <= 0)) {
      throw ArgumentError('Holding values are invalid.');
    }
  }

  Future<void> _insertValuation(
    DatabaseExecutor txn,
    AssetValuation valuation,
  ) async {
    await txn.insert(AssetValuationTable.tableName, {
      AssetValuationTable.id: valuation.id,
      AssetValuationTable.assetId: valuation.assetId,
      AssetValuationTable.totalValueMinor: valuation.totalValueMinor,
      AssetValuationTable.currencyCode: valuation.currencyCode,
      AssetValuationTable.valuationDate: _dateOnly(valuation.valuationDate),
      AssetValuationTable.source: valuation.source,
      AssetValuationTable.notes: valuation.notes,
      AssetValuationTable.createdAt: DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Holding _holdingFromRow(Map<String, Object?> row) => Holding(
    id: row[HoldingTable.id]! as String,
    assetId: row[HoldingTable.assetId]! as String,
    quantityValue: row[HoldingTable.quantityValue]! as int,
    quantityScale: row[HoldingTable.quantityScale]! as int,
    acquisitionCostMinor: row[HoldingTable.acquisitionCostMinor] as int?,
    costCurrencyCode: row[HoldingTable.costCurrencyCode] as String?,
    acquiredAt: row[HoldingTable.acquiredAt] == null
        ? null
        : DateTime.parse(row[HoldingTable.acquiredAt]! as String),
    notes: row[HoldingTable.notes] as String?,
  );

  AssetValuation _valuationFromRow(Map<String, Object?> row) => AssetValuation(
    id: row[AssetValuationTable.id]! as String,
    assetId: row[AssetValuationTable.assetId]! as String,
    totalValueMinor: row[AssetValuationTable.totalValueMinor]! as int,
    currencyCode: row[AssetValuationTable.currencyCode]! as String,
    valuationDate: DateTime.parse(
      row[AssetValuationTable.valuationDate]! as String,
    ),
    source: row[AssetValuationTable.source] as String?,
    notes: row[AssetValuationTable.notes] as String?,
  );

  static String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _Total {
  BigInt assets = BigInt.zero;
  BigInt cash = BigInt.zero;
}
