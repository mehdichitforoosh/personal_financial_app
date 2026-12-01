import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../providers/portfolio_providers.dart';

class NetWorthScreen extends ConsumerWidget {
  const NetWorthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final state = ref.watch(portfolioSummaryProvider(null));
    return Scaffold(
      appBar: AppBar(title: Text(strings.netWorth)),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadPortfolio} $error'),
          ),
        ),
        data: (summary) {
          if (summary.currencyTotals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  strings.noTrackedAssets,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final language = strings.isPersian ? 'fa' : 'en';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                strings.trackedAssets,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ...summary.currencyTotals.map(
                (total) => Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(total.currencyCode),
                        subtitle: Text(strings.trackedAssets),
                        trailing: Text(
                          MoneyFormatter.formatBigInt(
                            amountMinor: total.totalMinor,
                            currencyCode: total.currencyCode,
                            languageCode: language,
                          ),
                          textAlign: TextAlign.end,
                        ),
                      ),
                      const Divider(height: 1),
                      _Breakdown(
                        label: strings.portfolio,
                        amount: total.assetValuationMinor,
                        currency: total.currencyCode,
                        language: language,
                      ),
                      _Breakdown(
                        label: strings.cashAccounts,
                        amount: total.cashBalanceMinor,
                        currency: total.currencyCode,
                        language: language,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(strings.currencyTotalsDisclosure),
              const SizedBox(height: 12),
              Text(
                strings.liabilitiesNotTracked,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 8),
              Text(strings.noProfitLossDisclosure),
            ],
          );
        },
      ),
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({
    required this.label,
    required this.amount,
    required this.currency,
    required this.language,
  });

  final String label;
  final BigInt amount;
  final String currency;
  final String language;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    title: Text(label),
    trailing: Text(
      MoneyFormatter.formatBigInt(
        amountMinor: amount,
        currencyCode: currency,
        languageCode: language,
      ),
      textAlign: TextAlign.end,
    ),
  );
}
