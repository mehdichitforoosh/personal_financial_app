import 'portfolio_models.dart';

abstract interface class PortfolioRepository {
  Future<List<Asset>> getAssets({bool includeArchived = false});
  Future<Asset?> getAsset(String id, {DateTime? asOfDate});
  Future<void> createAsset(
    Asset asset, {
    Holding? initialHolding,
    AssetValuation? initialValuation,
  });
  Future<void> updateAssetName(String id, String name);
  Future<void> archiveAsset(String id);
  Future<void> saveHolding(Holding holding);
  Future<void> saveValuation(AssetValuation valuation);
  Future<PortfolioSummary> getSummary({DateTime? asOfDate});
}
