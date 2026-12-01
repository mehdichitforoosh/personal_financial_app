import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/core/storage/database/tables/account_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/ledger_entry_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/portfolio_table.dart';
import 'package:personal_financial_app/core/storage/database/tables/transaction_table.dart';
import 'package:personal_financial_app/features/portfolio/data/sqlite_portfolio_repository.dart';
import 'package:personal_financial_app/features/portfolio/domain/portfolio_models.dart';

void main() {
  final helper = DatabaseHelper.instance;
  late SqlitePortfolioRepository repository;

  setUp(() async {
    await helper.initialize(inMemory: true);
    repository = SqlitePortfolioRepository(helper);
  });

  tearDown(() async => helper.close());

  test(
    'creates an asset with related holding and valuation atomically',
    () async {
      final date = DateTime(2026, 1, 2);
      await repository.createAsset(
        _asset('gold'),
        initialHolding: _holding('gold-holding', 'gold', 1250, 2),
        initialValuation: _valuation('gold-value', 'gold', 9000, 'IRR', date),
      );
      final loaded = (await repository.getAssets()).single;
      expect(loaded.name, 'Gold');
      expect(loaded.holdings.single.quantityText, '12.50');
      expect(loaded.latestValuation!.totalValueMinor, 9000);
      expect(loaded.valuations, hasLength(1));

      final db = await helper.db;
      await db.execute('''
      CREATE TRIGGER reject_test_portfolio_valuation
      BEFORE INSERT ON ${AssetValuationTable.tableName}
      BEGIN
        SELECT RAISE(ABORT, 'test valuation failure');
      END
    ''');
      await expectLater(
        repository.createAsset(
          _asset('rollback'),
          initialHolding: _holding('rollback-holding', 'rollback', 10, 0),
          initialValuation: _valuation(
            'rollback-value',
            'rollback',
            100,
            'IRR',
            date,
          ),
        ),
        throwsA(anything),
      );
      expect(
        await db.query(
          AssetTable.tableName,
          where: '${AssetTable.id} = ?',
          whereArgs: ['rollback'],
        ),
        isEmpty,
      );
      expect(
        await db.query(
          HoldingTable.tableName,
          where: '${HoldingTable.id} = ?',
          whereArgs: ['rollback-holding'],
        ),
        isEmpty,
      );
    },
  );

  test('archives softly and retains holdings and valuation history', () async {
    await repository.createAsset(
      _asset('archived'),
      initialHolding: _holding('h1', 'archived', 25, 1),
      initialValuation: _valuation(
        'v1',
        'archived',
        500,
        'IRR',
        DateTime(2026, 1, 1),
      ),
    );
    await repository.archiveAsset('archived');
    expect(await repository.getAssets(), isEmpty);
    final retained = (await repository.getAssets(includeArchived: true)).single;
    expect(retained.isArchived, isTrue);
    expect(retained.holdings, hasLength(1));
    expect(retained.valuations, hasLength(1));
    await expectLater(
      repository.updateAssetName('archived', 'Changed'),
      throwsStateError,
    );
    await expectLater(repository.archiveAsset('archived'), throwsStateError);
  });

  test(
    'edits asset description without changing financial interpretation',
    () async {
      await repository.createAsset(_asset('metadata', currency: 'USD'));
      await repository.updateAssetName('metadata', 'Updated name');
      final asset = (await repository.getAsset('metadata'))!;
      expect(asset.name, 'Updated name');
      expect(asset.assetClass, AssetClass.gold);
      expect(asset.quantityUnit, 'gram');
      expect(asset.valuationCurrencyCode, 'USD');
    },
  );

  test(
    'selects latest valuation by chronology and honors as-of dates',
    () async {
      await repository.createAsset(_asset('timeline'));
      await repository.saveValuation(
        _valuation(
          'later-inserted-old-date',
          'timeline',
          100,
          'IRR',
          DateTime(2024, 1, 1),
        ),
      );
      await repository.saveValuation(
        _valuation('future', 'timeline', 300, 'IRR', DateTime(2027, 1, 1)),
      );
      await repository.saveValuation(
        _valuation('middle', 'timeline', 200, 'IRR', DateTime(2025, 1, 1)),
      );

      expect(
        (await repository.getAsset('timeline'))!.latestValuation!.id,
        'future',
      );
      expect(
        (await repository.getAsset(
          'timeline',
          asOfDate: DateTime(2025, 12, 31),
        ))!.latestValuation!.id,
        'middle',
      );
      expect(
        (await repository.getAsset(
          'timeline',
          asOfDate: DateTime(2023, 12, 31),
        ))!.latestValuation,
        isNull,
      );
      expect(
        await (await helper.db).query(LedgerEntryTable.tableName),
        isEmpty,
      );
    },
  );

  test(
    'groups latest asset values and as-of cash balances by currency',
    () async {
      await repository.createAsset(
        _asset('irr-asset'),
        initialValuation: _valuation(
          'irr-value',
          'irr-asset',
          400,
          'IRR',
          DateTime(2024, 1, 1),
        ),
      );
      await repository.createAsset(
        _asset('usd-asset', currency: 'USD'),
        initialValuation: _valuation(
          'usd-value',
          'usd-asset',
          250,
          'USD',
          DateTime(2024, 1, 1),
        ),
      );
      await _insertAccount(id: 'irr-account', currency: 'IRR', opening: 1000);
      await _insertLedgerMovement(
        id: 'movement-before',
        accountId: 'irr-account',
        amount: -100,
        date: '2024-06-01',
      );
      await _insertLedgerMovement(
        id: 'movement-after',
        accountId: 'irr-account',
        amount: -300,
        date: '2025-01-01',
      );
      await _insertAccount(
        id: 'archived-account',
        currency: 'IRR',
        opening: 9000,
        archived: true,
      );
      final summary = await repository.getSummary(
        asOfDate: DateTime(2024, 12, 31),
      );
      expect(summary.liabilitiesTracked, isFalse);
      expect(summary.currencyTotals.map((item) => item.currencyCode), [
        'IRR',
        'USD',
      ]);
      final irr = summary.currencyTotals.first;
      final usd = summary.currencyTotals.last;
      expect(irr.assetValuationMinor, BigInt.from(400));
      expect(irr.cashBalanceMinor, BigInt.from(900));
      expect(irr.totalMinor, BigInt.from(1300));
      expect(usd.totalMinor, BigInt.from(250));

      final current = await repository.getSummary(
        asOfDate: DateTime(2025, 1, 1),
      );
      expect(current.currencyTotals.first.cashBalanceMinor, BigInt.from(600));
    },
  );

  test('rejects valuation currency drift and nonpositive values', () async {
    await repository.createAsset(_asset('fixed-currency', currency: 'USD'));
    await expectLater(
      repository.saveValuation(
        _valuation(
          'wrong-currency',
          'fixed-currency',
          10,
          'IRR',
          DateTime(2025),
        ),
      ),
      throwsStateError,
    );
    await expectLater(
      repository.saveValuation(
        _valuation('zero', 'fixed-currency', 0, 'USD', DateTime(2025)),
      ),
      throwsArgumentError,
    );
    expect((await repository.getAsset('fixed-currency'))!.valuations, isEmpty);
  });

  test(
    'aggregates currency totals with BigInt beyond SQLite int64 range',
    () async {
      final maximum = 9223372036854775807;
      for (var index = 0; index < 2; index++) {
        final id = 'large-$index';
        await repository.createAsset(
          _asset(id),
          initialValuation: _valuation(
            '$id-value',
            id,
            maximum,
            'IRR',
            DateTime(2026, 1, 1),
          ),
        );
      }

      final summary = await repository.getSummary(
        asOfDate: DateTime(2026, 1, 1),
      );
      expect(
        summary.currencyTotals.single.assetValuationMinor,
        BigInt.from(maximum) * BigInt.from(2),
      );
      expect(
        summary.currencyTotals.single.totalMinor,
        BigInt.from(maximum) * BigInt.from(2),
      );
    },
  );

  test(
    'updates holding exact quantity without changing valuation history',
    () async {
      await repository.createAsset(
        _asset('exact'),
        initialHolding: _holding('quantity', 'exact', 125, 2),
        initialValuation: _valuation(
          'initial-value',
          'exact',
          1000,
          'IRR',
          DateTime(2025),
        ),
      );
      await repository.saveHolding(_holding('quantity', 'exact', 987654321, 6));
      final asset = (await repository.getAsset('exact'))!;
      expect(asset.holdings.single.quantityValue, 987654321);
      expect(asset.holdings.single.quantityScale, 6);
      expect(asset.latestValuation!.totalValueMinor, 1000);
      expect(asset.valuations, hasLength(1));
    },
  );
}

Asset _asset(String id, {String currency = 'IRR'}) {
  final now = DateTime(2026, 1, 1);
  return Asset(
    id: id,
    name: id == 'gold' ? 'Gold' : id,
    assetClass: AssetClass.gold,
    quantityUnit: 'gram',
    valuationCurrencyCode: currency,
    createdAt: now,
    updatedAt: now,
  );
}

Holding _holding(String id, String assetId, int value, int scale) => Holding(
  id: id,
  assetId: assetId,
  quantityValue: value,
  quantityScale: scale,
);

AssetValuation _valuation(
  String id,
  String assetId,
  int value,
  String currency,
  DateTime date,
) => AssetValuation(
  id: id,
  assetId: assetId,
  totalValueMinor: value,
  currencyCode: currency,
  valuationDate: date,
);

Future<void> _insertAccount({
  required String id,
  required String currency,
  required int opening,
  bool archived = false,
}) async {
  final db = await DatabaseHelper.instance.db;
  await db.insert(AccountTable.tableName, {
    AccountTable.id: id,
    AccountTable.name: id,
    AccountTable.accountType: 'cash',
    AccountTable.currencyCode: currency,
    AccountTable.openingBalanceMinor: opening,
    AccountTable.openingBalanceDate: '2024-01-01T00:00:00.000',
    AccountTable.isArchived: archived ? 1 : 0,
    AccountTable.createdAt: '2024-01-01T00:00:00.000Z',
    AccountTable.updatedAt: '2024-01-01T00:00:00.000Z',
  });
}

Future<void> _insertLedgerMovement({
  required String id,
  required String accountId,
  required int amount,
  required String date,
}) async {
  final db = await DatabaseHelper.instance.db;
  await db.insert(TransactionTable.tableName, {
    TransactionTable.id: id,
    TransactionTable.transactionType: 'income',
    TransactionTable.status: 'posted',
    TransactionTable.occurredAtUtc: '${date}T12:00:00.000Z',
    TransactionTable.localDate: date,
    TransactionTable.accountId: accountId,
    TransactionTable.amountMinor: amount.abs(),
    TransactionTable.currencyCode: 'IRR',
    TransactionTable.source: 'manual',
    TransactionTable.createdAt: '${date}T12:00:00.000Z',
    TransactionTable.updatedAt: '${date}T12:00:00.000Z',
  });
  await db.insert(LedgerEntryTable.tableName, {
    LedgerEntryTable.id: '$id-ledger',
    LedgerEntryTable.transactionId: id,
    LedgerEntryTable.accountId: accountId,
    LedgerEntryTable.entryRole: 'primary',
    LedgerEntryTable.amountMinorSigned: amount,
    LedgerEntryTable.currencyCode: 'IRR',
    LedgerEntryTable.effectiveAt: '${date}T12:00:00.000Z',
    LedgerEntryTable.createdAt: '${date}T12:00:00.000Z',
  });
}
