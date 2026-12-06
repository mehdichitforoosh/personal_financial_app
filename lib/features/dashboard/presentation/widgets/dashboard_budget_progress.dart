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
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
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
                        FilledButton.tonalIcon(
                          onPressed: () => context.push('/budgets'),
                          icon: const Icon(EneftyIcons.note_outline),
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

    final isOver = cap != null && actual > cap;
    final progressColor = isOver
        ? const Color(0xFFEF4444)
        : (ratio != null && ratio > 0.85
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981));

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${strings.currencyName(budget.currencyCode)} (${budget.currencyCode})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (cap != null)
                  Text(
                    isOver
                        ? strings.budgetOverspent
                        : '${strings.remaining}: ${_money(cap - actual, budget.currencyCode, language)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: progressColor,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${strings.spent}: ${_money(actual, budget.currencyCode, language)}',
                  style: const TextStyle(fontSize: 13),
                ),
                if (cap != null)
                  Text(
                    '${strings.totalLimit}: ${_money(cap, budget.currencyCode, language)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
              ],
            ),
            if (ratio != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: progressColor.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                ),
              ),
            ],
            for (final category in budget.categoryActuals)
              _CategoryProgress(
                category: category,
                currencyCode: budget.currencyCode,
                languageCode: language,
              ),
            const SizedBox(height: 10),
            Text(
              strings.monthlyBudgetCurrencyDisclosure(budget.currencyCode),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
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
    final actual = category.actualMinor;
    final ratio = cap == null || cap <= 0
        ? null
        : (actual / cap).clamp(0.0, 1.0);
    final isOver = cap != null && actual > cap;
    final progressColor = isOver
        ? const Color(0xFFEF4444)
        : (ratio != null && ratio > 0.85
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981));

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                category.nameFor(languageCode),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Text(
                '${strings.spent}: ${_money(actual)}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          if (cap != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isOver ? strings.budgetOverspent : '${strings.remaining}: ${_money(cap - actual)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: progressColor,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${strings.totalLimit}: ${_money(cap)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: progressColor.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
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
