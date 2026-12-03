import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../providers/portfolio_providers.dart';

class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final assets = ref.watch(portfolioAssetsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.portfolio),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () => context.push('/portfolio/new'),
              icon: const Icon(EneftyIcons.add_outline, size: 18),
              label: Text(strings.addAsset),
            ),
          ),
        ],
      ),
      body: assets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadPortfolio} $error'),
          ),
        ),
        data: (items) => items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(EneftyIcons.chart_2_outline, size: 44),
                      const SizedBox(height: 12),
                      Text(strings.noAssets),
                      const SizedBox(height: 8),
                      Text(
                        strings.portfolioEmptyHint,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final asset = items[index];
                  final valuation = asset.latestValuation;
                  return ListTile(
                    leading: const CircleAvatar(
                      child: Icon(EneftyIcons.wallet_2_outline),
                    ),
                    title: Text(asset.name),
                    subtitle: Text(
                      '${strings.assetClassName(asset.assetClass)} · ${asset.quantityUnit}',
                    ),
                    trailing: valuation == null
                        ? null
                        : Text(
                            MoneyFormatter.format(
                              amountMinor: valuation.totalValueMinor,
                              currencyCode: valuation.currencyCode,
                              languageCode: strings.isPersian ? 'fa' : 'en',
                            ),
                            textAlign: TextAlign.end,
                          ),
                    onTap: () => context.push('/portfolio/${asset.id}'),
                  );
                },
              ),
      ),
    );
  }
}
