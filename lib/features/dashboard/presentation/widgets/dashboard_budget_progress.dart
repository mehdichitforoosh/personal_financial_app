import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../../../core/money/money_formatter.dart';
import '../../../budgets/domain/monthly_budget.dart';
import '../../../budgets/providers/budget_providers.dart';
import 'dashboard_error_state.dart';

class DashboardBudgetProgress extends ConsumerWidget {
  const DashboardBudgetProgress({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final budgets = ref.watch(currentMonthBudgetsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.monthlyBudgetProgress,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        budgets.when(
          loading: () => const Card(
            child: SizedBox(
              height: 96,
              child: Center(child: CircularProgressIndicator()),
            ),
          ),
          error: (error, stackTrace) => DashboardErrorState(
            title: strings.couldNotLoadBudgetProgress,
            retryLabel: strings.retry,
            message: error.toString(),
            onRetry: () => ref.invalidate(currentMonthBudgetsProvider),
          ),
          data: (items) => items.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(strings.noCurrentBudget),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/budgets'),
                          icon: const Icon(EneftyIcons.chart_2_outline),
                          label: Text(strings.manageBudgets),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final budget in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _BudgetProgressCard(budget: budget),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _BudgetProgressCard extends StatelessWidget {
  const _BudgetProgressCard({required this.budget});

  final MonthlyBudget budget;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final cap = budget.totalLimitMinor;
    final actual = budget.totalActualMinor;
    final ratio = cap == null || cap <= 0
        ? null
        : (actual / cap).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${strings.currencyName(budget.currencyCode)} (${budget.currencyCode})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              '${strings.spent}: ${_money(actual, budget.currencyCode, language)}'
              '${cap == null ? ' · ${strings.uncapped}' : ' · ${strings.totalLimit}: ${_money(cap, budget.currencyCode, language)}'}',
            ),
            if (ratio != null) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(value: ratio),
              const SizedBox(height: 4),
              Text(
                '${strings.remaining}: ${_money(cap! - actual, budget.currencyCode, language)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            for (final category in budget.categoryActuals)
              _CategoryProgress(
                category: category,
                currencyCode: budget.currencyCode,
                languageCode: language,
              ),
            const SizedBox(height: 8),
            Text(
              strings.monthlyBudgetCurrencyDisclosure(budget.currencyCode),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static String _money(int amount, String currency, String language) =>
      MoneyFormatter.format(
        amountMinor: amount,
        currencyCode: currency,
        languageCode: language,
      );
}

class _CategoryProgress extends StatelessWidget {
  const _CategoryProgress({
    required this.category,
    required this.currencyCode,
    required this.languageCode,
  });

  final BudgetCategoryActual category;
  final String currencyCode;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final cap = category.limitMinor;
    final ratio = cap == null || cap <= 0
        ? null
        : (category.actualMinor / cap).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(category.nameFor(languageCode)),
          Text(
            '${strings.spent}: ${_money(category.actualMinor)}'
            '${cap == null ? ' · ${strings.uncapped}' : ' · ${strings.remaining}: ${_money(cap - category.actualMinor)}'}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (ratio != null) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(value: ratio),
          ],
        ],
      ),
    );
  }

  String _money(int amount) => MoneyFormatter.format(
    amountMinor: amount,
    currencyCode: currencyCode,
    languageCode: languageCode,
  );
}
