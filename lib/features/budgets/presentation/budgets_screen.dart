import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../domain/monthly_budget.dart';
import '../providers/budget_providers.dart';
import '../../settings/providers/settings_providers.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final budgets = ref.watch(budgetsProvider);
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    return Scaffold(
      appBar: AppBar(title: Text(strings.monthlyBudgets)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(budgetsProvider.future),
        child: budgets.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardErrorState(
                title: strings.couldNotLoadBudgets,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(budgetsProvider),
              ),
            ],
          ),
          data: (items) => items.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    DashboardEmptyState(
                      title: strings.noBudgets,
                      description: strings.createFirstBudget,
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [
                    for (final budget in items)
                      _BudgetCard(
                        budget: budget,
                        calendarSystem: calendarSystem,
                        onEdit: budget.isArchived
                            ? null
                            : () => context.push('/budgets/${budget.id}/edit'),
                        onArchive: budget.isArchived
                            ? null
                            : () => _archiveBudget(context, ref, budget),
                      ),
                  ],
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budgets_add',
        onPressed: () => context.push('/budgets/new'),
        icon: const Icon(EneftyIcons.add_outline),
        label: Text(strings.addBudget),
      ),
    );
  }

  Future<void> _archiveBudget(
    BuildContext context,
    WidgetRef ref,
    MonthlyBudget budget,
  ) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.archiveBudget),
        content: Text(strings.archiveBudgetConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.archiveBudget),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(archiveBudgetProvider)(budget.id);
      invalidateBudgetQueries(ref, budgetId: budget.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.budgetArchived)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.couldNotSaveBudget)));
      }
    }
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.calendarSystem,
    required this.onEdit,
    required this.onArchive,
  });

  final MonthlyBudget budget;
  final CalendarSystem calendarSystem;
  final VoidCallback? onEdit;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final colors = Theme.of(context).colorScheme;
    final monthLabel = formatAppMonth(
      budget.month,
      languageCode: languageCode,
      calendarSystem: calendarSystem,
    );
    final totalCap = budget.totalLimitMinor;
    final ratio = totalCap == null || totalCap == 0
        ? 0.0
        : (budget.totalActualMinor / totalCap).clamp(0.0, 1.0);
    final totalStatus =
        '${strings.spent}: ${_money(budget.totalActualMinor, budget.currencyCode, languageCode)}'
        '\n${totalCap == null ? '${strings.remaining}: ${strings.uncapped}' : '${strings.remaining}: ${_money(totalCap - budget.totalActualMinor, budget.currencyCode, languageCode)}'}';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey('budget_${budget.id}'),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Icon(
            EneftyIcons.chart_2_outline,
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Row(
          children: [
            Expanded(child: Text(monthLabel)),
            if (budget.isArchived || budget.isEnded)
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  budget.isArchived
                      ? strings.archivedBudget
                      : strings.endedBudget,
                ),
              ),
          ],
        ),
        subtitle: Text(
          '${strings.currencyName(budget.currencyCode)} · $totalStatus',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (totalCap != null) ...[
            LinearProgressIndicator(value: ratio),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${strings.totalLimit}: ${_money(totalCap, budget.currencyCode, languageCode)}',
              ),
            ),
          ],
          if (budget.categoryActuals.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(strings.noCategoriesForType),
            )
          else
            for (final category in budget.categoryActuals)
              _CategoryActualRow(
                category: category,
                currencyCode: budget.currencyCode,
              ),
          const SizedBox(height: 8),
          Text(
            strings.budgetCurrencyDisclosure,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (onEdit != null || onArchive != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: 8,
                children: [
                  if (onEdit != null)
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(EneftyIcons.edit_2_outline),
                      label: Text(strings.editBudget),
                    ),
                  if (onArchive != null)
                    TextButton.icon(
                      onPressed: onArchive,
                      icon: const Icon(EneftyIcons.archive_outline),
                      label: Text(strings.archiveBudget),
                    ),
                ],
              ),
            ),
        ],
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

class _CategoryActualRow extends StatelessWidget {
  const _CategoryActualRow({
    required this.category,
    required this.currencyCode,
  });

  final BudgetCategoryActual category;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final cap = category.limitMinor;
    final ratio = cap == null || cap == 0
        ? 0.0
        : (category.actualMinor / cap).clamp(0.0, 1.0);
    final remainder = cap == null
        ? strings.uncapped
        : '${strings.remaining}: ${MoneyFormatter.format(amountMinor: cap - category.actualMinor, currencyCode: currencyCode, languageCode: language)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(category.nameFor(language)),
          Text(
            '${strings.spent}: ${MoneyFormatter.format(amountMinor: category.actualMinor, currencyCode: currencyCode, languageCode: language)}'
            '${cap == null ? '' : ' · ${strings.categoryLimits}: ${MoneyFormatter.format(amountMinor: cap, currencyCode: currencyCode, languageCode: language)}'}'
            ' · $remainder',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (cap != null) ...[
            const SizedBox(height: 4),
            LinearProgressIndicator(value: ratio),
          ],
        ],
      ),
    );
  }
}
