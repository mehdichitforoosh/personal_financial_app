import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../domain/portfolio_models.dart';
import '../providers/portfolio_providers.dart';

class PortfolioScreen extends ConsumerStatefulWidget {
  const PortfolioScreen({super.key});

  @override
  ConsumerState<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends ConsumerState<PortfolioScreen> {
  AssetClass? _filter;
  String _searchQuery = '';
  String _sortBy = 'value_desc'; // 'value_desc', 'value_asc', 'name'

  @override
  Widget build(BuildContext context) {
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
        data: (items) {
          final filteredItems = items.where((asset) {
            final matchesClass = _filter == null || asset.assetClass == _filter;
            final name = asset.name.toLowerCase();
            final matchesSearch = _searchQuery.isEmpty ||
                name.contains(_searchQuery.trim().toLowerCase()) ||
                asset.quantityUnit.toLowerCase().contains(_searchQuery.trim().toLowerCase());
            return matchesClass && matchesSearch;
          }).toList();

          // Sort
          filteredItems.sort((a, b) {
            final valA = a.latestValuation?.totalValueMinor ?? 0;
            final valB = b.latestValuation?.totalValueMinor ?? 0;
            if (_sortBy == 'value_desc') {
              return valB.compareTo(valA);
            } else if (_sortBy == 'value_asc') {
              return valA.compareTo(valB);
            } else {
              return a.name.compareTo(b.name);
            }
          });

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              AppListHeaderBar<AssetClass?>(
                searchHint: strings.isPersian
                    ? 'جستجوی دارایی...'
                    : 'Search assets...',
                searchQuery: _searchQuery,
                onSearchChanged: (value) =>
                    setState(() => _searchQuery = value),
                onSortPressed: () => _showSortSheet(context),
                hasActiveSort: _sortBy != 'value_desc',
                filterOptions: [
                  FilterChipOption(
                    label: strings.allCategories,
                    value: null,
                  ),
                  FilterChipOption(
                    label: strings.assetClassName(AssetClass.gold),
                    value: AssetClass.gold,
                  ),
                  FilterChipOption(
                    label: strings.assetClassName(AssetClass.shares),
                    value: AssetClass.shares,
                  ),
                  FilterChipOption(
                    label: strings.assetClassName(AssetClass.crypto),
                    value: AssetClass.crypto,
                  ),
                  FilterChipOption(
                    label: strings.assetClassName(AssetClass.property),
                    value: AssetClass.property,
                  ),
                ],
                selectedFilter: _filter,
                onFilterSelected: (value) =>
                    setState(() => _filter = value),
              ),
              const SizedBox(height: 16),
              if (filteredItems.isEmpty)
                Center(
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
              else
                for (final asset in filteredItems)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(EneftyIcons.wallet_2_outline),
                      ),
                      title: Text(asset.name),
                      subtitle: Text(
                        '${strings.assetClassName(asset.assetClass)} · ${asset.quantityUnit}',
                      ),
                      trailing: asset.latestValuation == null
                          ? null
                          : Text(
                              MoneyFormatter.format(
                                amountMinor: asset.latestValuation!.totalValueMinor,
                                currencyCode: asset.latestValuation!.currencyCode,
                                languageCode: strings.isPersian ? 'fa' : 'en',
                              ),
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                      onTap: () => context.push('/portfolio/${asset.id}'),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showSortSheet(BuildContext context) async {
    final strings = AppStrings.of(context);
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                strings.isPersian ? 'بیشترین ارزش' : 'Highest Value',
              ),
              trailing: _sortBy == 'value_desc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'value_desc'),
            ),
            ListTile(
              title: Text(
                strings.isPersian ? 'کمترین ارزش' : 'Lowest Value',
              ),
              trailing: _sortBy == 'value_asc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'value_asc'),
            ),
            ListTile(
              title: Text(strings.isPersian ? 'نام دارایی' : 'Asset Name'),
              trailing: _sortBy == 'name'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'name'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _sortBy = selected);
    }
  }
}
