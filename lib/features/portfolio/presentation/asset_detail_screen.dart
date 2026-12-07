import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../domain/portfolio_models.dart';
import '../providers/portfolio_providers.dart';
import '../../settings/providers/settings_providers.dart';

class AssetDetailScreen extends ConsumerWidget {
  const AssetDetailScreen({required this.assetId, super.key});
  final String assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final state = ref.watch(portfolioAssetProvider(assetId));
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.assetDetails),
        actions: [
          if (state.asData?.value case final asset? when !asset.isArchived)
            PopupMenuButton<String>(
              onSelected: (action) async {
                if (action == 'edit') {
                  await context.push('/portfolio/${asset.id}/edit');
                } else if (action == 'archive') {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(strings.archiveAsset),
                      content: Text(
                        strings.archiveAssetConfirmation(asset.name),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text(strings.cancel),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text(strings.archiveAsset),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    try {
                      await ref
                          .read(portfolioRepositoryProvider)
                          .archiveAsset(asset.id);
                      ref
                        ..invalidate(portfolioAssetsProvider)
                        ..invalidate(portfolioAssetProvider(asset.id))
                        ..invalidate(portfolioSummaryProvider(null));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.assetArchived)),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${strings.couldNotSavePortfolio} $error',
                            ),
                          ),
                        );
                      }
                    }
                  }
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'edit', child: Text(strings.editAsset)),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(strings.archiveAsset),
                ),
              ],
            ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadAsset} $error'),
          ),
        ),
        data: (asset) => asset == null
            ? Center(child: Text(strings.couldNotLoadAsset))
            : _buildAsset(context, ref, asset, strings),
      ),
    );
  }

  Widget _buildAsset(
    BuildContext context,
    WidgetRef ref,
    Asset asset,
    AppStrings strings,
  ) {
    final language = strings.isPersian ? 'fa' : 'en';
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final latest = asset.latestValuation;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(asset.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          '${strings.assetClassName(asset.assetClass)} · ${asset.quantityUnitFor(language)} · ${asset.valuationCurrencyCode}',
        ),
        if (asset.isArchived) ...[
          const SizedBox(height: 12),
          Text(strings.archivedAccount),
        ],
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(EneftyIcons.chart_2_outline),
            title: Text(strings.totalValue),
            subtitle: Text(
              latest == null
                  ? strings.noValuations
                  : MoneyFormatter.format(
                      amountMinor: latest.totalValueMinor,
                      currencyCode: latest.currencyCode,
                      languageCode: language,
                    ),
            ),
            trailing: latest == null
                ? null
                : Text(
                    formatAppDate(
                      latest.valuationDate,
                      languageCode: language,
                      calendarSystem: calendarSystem,
                    ),
                  ),
          ),
        ),
        if (!asset.isArchived) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/portfolio/${asset.id}/holdings/new'),
                icon: const Icon(EneftyIcons.add_outline),
                label: Text(strings.createHolding),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    context.push('/portfolio/${asset.id}/valuations/new'),
                icon: const Icon(EneftyIcons.chart_2_outline),
                label: Text(strings.addValuation),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        Text(
          strings.createHolding,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        if (asset.holdings.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(strings.noHoldings),
          )
        else
          ...asset.holdings.map(
            (holding) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${holding.quantityTextFor(language)} ${asset.quantityUnitFor(language)}'),
              subtitle: Text(
                [
                  if (holding.acquisitionCostMinor != null)
                    '${strings.acquisitionCost}: ${MoneyFormatter.format(amountMinor: holding.acquisitionCostMinor!, currencyCode: holding.costCurrencyCode!, languageCode: language)}',
                  if (holding.notes?.isNotEmpty == true) holding.notes!,
                ].join(' · '),
              ),
              trailing: !asset.isArchived
                  ? IconButton(
                      tooltip: strings.editHolding,
                      icon: const Icon(EneftyIcons.edit_2_outline),
                      onPressed: () => context.push(
                        '/portfolio/${asset.id}/holdings/${holding.id}/edit',
                      ),
                    )
                  : null,
            ),
          ),
        const SizedBox(height: 16),
        Text(
          strings.valuationHistory,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        if (asset.valuations.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(strings.noValuations),
          )
        else
          ...asset.valuations.map(
            (valuation) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                MoneyFormatter.format(
                  amountMinor: valuation.totalValueMinor,
                  currencyCode: valuation.currencyCode,
                  languageCode: language,
                ),
              ),
              subtitle: Text(
                [
                  formatAppDate(
                    valuation.valuationDate,
                    languageCode: language,
                    calendarSystem: calendarSystem,
                  ),
                  if (valuation.source?.isNotEmpty == true) valuation.source!,
                  if (valuation.notes?.isNotEmpty == true) valuation.notes!,
                ].join(' · '),
              ),
              trailing: valuation.id == latest?.id
                  ? const Icon(EneftyIcons.tick_circle_outline)
                  : null,
            ),
          ),
        const SizedBox(height: 8),
        Text(strings.noProfitLossDisclosure),
      ],
    );
  }
}
