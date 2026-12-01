import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_portfolio_repository.dart';
import '../domain/portfolio_models.dart';
import '../domain/portfolio_repository.dart';

final portfolioRepositoryProvider = Provider<PortfolioRepository>(
  (ref) => SqlitePortfolioRepository(DatabaseHelper.instance),
);

final portfolioAssetsProvider = FutureProvider<List<Asset>>(
  (ref) => ref.watch(portfolioRepositoryProvider).getAssets(),
);

final portfolioAssetProvider = FutureProvider.family<Asset?, String>((ref, id) {
  return ref.watch(portfolioRepositoryProvider).getAsset(id);
});

final portfolioSummaryProvider =
    FutureProvider.family<PortfolioSummary, DateTime?>((ref, asOfDate) {
      return ref
          .watch(portfolioRepositoryProvider)
          .getSummary(asOfDate: asOfDate);
    });
