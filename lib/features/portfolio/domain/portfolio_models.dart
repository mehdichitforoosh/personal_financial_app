import '../../../core/utils/farsi_digits.dart';

enum AssetClass {
  gold('gold'),
  shares('shares'),
  funds('funds'),
  crypto('crypto'),
  fx('fx'),
  property('property'),
  vehicle('vehicle'),
  other('other');

  const AssetClass(this.storageValue);
  final String storageValue;

  static AssetClass fromStorage(String value) =>
      AssetClass.values.firstWhere((item) => item.storageValue == value);
}

class Asset {
  const Asset({
    required this.id,
    required this.name,
    required this.assetClass,
    required this.quantityUnit,
    required this.valuationCurrencyCode,
    required this.createdAt,
    required this.updatedAt,
    this.isArchived = false,
    this.latestValuation,
    this.holdings = const [],
    this.valuations = const [],
  });

  final String id;
  final String name;
  final AssetClass assetClass;
  final String quantityUnit;
  final String valuationCurrencyCode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isArchived;
  final AssetValuation? latestValuation;
  final List<Holding> holdings;
  final List<AssetValuation> valuations;

  String quantityUnitFor(String languageCode) =>
      localizeNumber(quantityUnit, languageCode);
}

class Holding {
  const Holding({
    required this.id,
    required this.assetId,
    required this.quantityValue,
    required this.quantityScale,
    this.acquisitionCostMinor,
    this.costCurrencyCode,
    this.acquiredAt,
    this.notes,
  });

  final String id;
  final String assetId;
  final int quantityValue;
  final int quantityScale;
  final int? acquisitionCostMinor;
  final String? costCurrencyCode;
  final DateTime? acquiredAt;
  final String? notes;

  String get quantityText {
    final digits = quantityValue.toString().padLeft(quantityScale + 1, '0');
    if (quantityScale == 0) return digits;
    final point = digits.length - quantityScale;
    return '${digits.substring(0, point)}.${digits.substring(point)}';
  }

  String quantityTextFor(String languageCode) =>
      localizeNumber(quantityText, languageCode);
}

class AssetValuation {
  const AssetValuation({
    required this.id,
    required this.assetId,
    required this.totalValueMinor,
    required this.currencyCode,
    required this.valuationDate,
    this.source,
    this.notes,
  });

  final String id;
  final String assetId;
  final int totalValueMinor;
  final String currencyCode;
  final DateTime valuationDate;
  final String? source;
  final String? notes;
}

class CurrencyAssetTotal {
  const CurrencyAssetTotal({
    required this.currencyCode,
    required this.totalMinor,
    required this.assetValuationMinor,
    required this.cashBalanceMinor,
  });

  final String currencyCode;
  final BigInt totalMinor;
  final BigInt assetValuationMinor;
  final BigInt cashBalanceMinor;
}

class PortfolioSummary {
  const PortfolioSummary({
    required this.asOfDate,
    required this.currencyTotals,
    this.liabilitiesTracked = false,
  });

  final DateTime asOfDate;
  final List<CurrencyAssetTotal> currencyTotals;
  final bool liabilitiesTracked;
}
