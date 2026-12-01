import 'currency_table.dart';

class AssetTable {
  static const tableName = 'assets';
  static const id = 'id';
  static const name = 'name';
  static const assetClass = 'asset_class';
  static const quantityUnit = 'quantity_unit';
  static const valuationCurrencyCode = 'valuation_currency_code';
  static const isArchived = 'is_archived';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $name TEXT NOT NULL CHECK (length(trim($name)) > 0),
      $assetClass TEXT NOT NULL CHECK ($assetClass IN
        ('gold', 'shares', 'funds', 'crypto', 'fx', 'property', 'vehicle', 'other')),
      $quantityUnit TEXT NOT NULL CHECK (length(trim($quantityUnit)) > 0),
      $valuationCurrencyCode TEXT NOT NULL,
      $isArchived INTEGER NOT NULL DEFAULT 0 CHECK ($isArchived IN (0, 1)),
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL,
      FOREIGN KEY ($valuationCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createActiveIndex =
      'CREATE INDEX idx_assets_active_name ON $tableName($isArchived, $name COLLATE NOCASE)';
}

class HoldingTable {
  static const tableName = 'holdings';
  static const id = 'id';
  static const assetId = 'asset_id';
  static const quantityValue = 'quantity_value';
  static const quantityScale = 'quantity_scale';
  static const acquisitionCostMinor = 'acquisition_cost_minor';
  static const costCurrencyCode = 'cost_currency_code';
  static const acquiredAt = 'acquired_at';
  static const notes = 'notes';
  static const createdAt = 'created_at';
  static const updatedAt = 'updated_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $assetId TEXT NOT NULL,
      $quantityValue INTEGER NOT NULL CHECK ($quantityValue > 0),
      $quantityScale INTEGER NOT NULL CHECK ($quantityScale BETWEEN 0 AND 6),
      $acquisitionCostMinor INTEGER CHECK ($acquisitionCostMinor > 0),
      $costCurrencyCode TEXT,
      $acquiredAt TEXT,
      $notes TEXT,
      $createdAt TEXT NOT NULL,
      $updatedAt TEXT NOT NULL,
      CHECK (($acquisitionCostMinor IS NULL AND $costCurrencyCode IS NULL)
        OR ($acquisitionCostMinor IS NOT NULL AND $costCurrencyCode IS NOT NULL)),
      FOREIGN KEY ($assetId) REFERENCES ${AssetTable.tableName}(${AssetTable.id}),
      FOREIGN KEY ($costCurrencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createAssetIndex =
      'CREATE INDEX idx_holdings_asset ON $tableName($assetId, $createdAt)';
}

class AssetValuationTable {
  static const tableName = 'asset_valuations';
  static const id = 'id';
  static const assetId = 'asset_id';
  static const totalValueMinor = 'total_value_minor';
  static const currencyCode = 'currency_code';
  static const valuationDate = 'valuation_date';
  static const source = 'source';
  static const notes = 'notes';
  static const createdAt = 'created_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $id TEXT PRIMARY KEY,
      $assetId TEXT NOT NULL,
      $totalValueMinor INTEGER NOT NULL CHECK ($totalValueMinor > 0),
      $currencyCode TEXT NOT NULL,
      $valuationDate TEXT NOT NULL,
      $source TEXT,
      $notes TEXT,
      $createdAt TEXT NOT NULL,
      FOREIGN KEY ($assetId) REFERENCES ${AssetTable.tableName}(${AssetTable.id}),
      FOREIGN KEY ($currencyCode) REFERENCES ${CurrencyTable.tableName}(${CurrencyTable.code})
    )
  ''';

  static const createLatestIndex =
      'CREATE INDEX idx_asset_valuations_latest ON $tableName($assetId, $valuationDate DESC, $createdAt DESC)';
}
