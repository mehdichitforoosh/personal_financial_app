import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../../settings/providers/settings_providers.dart';
import '../domain/monthly_budget.dart';
import '../providers/budget_providers.dart';
import 'widgets/budget_card.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  String _filter = 'all'; // 'all', 'active', 'over', 'ended'
  String _searchQuery = '';
  String _sortBy = 'month_desc'; // 'month_desc', 'month_asc', 'limit_desc'

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final budgets = ref.watch(budgetsProvider);
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final languageCode = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.monthlyBudgets),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () => context.push('/budgets/new'),
              icon: const Icon(EneftyIcons.add_outline, size: 18),
              label: Text(strings.addBudget),
            ),
          ),
        ],
      ),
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
          data: (items) {
            final filteredItems = items.where((budget) {
              final monthLabel = formatAppMonth(
                budget.month,
                languageCode: languageCode,
                calendarSystem: calendarSystem,
              ).toLowerCase();
              final matchesSearch =
                  _searchQuery.isEmpty ||
                  monthLabel.contains(_searchQuery.trim().toLowerCase()) ||
                  budget.currencyCode.toLowerCase().contains(
                    _searchQuery.trim().toLowerCase(),
                  );

              final totalCap = budget.totalLimitMinor;
              final actual = budget.totalActualMinor;
              final isOver = totalCap != null && actual > totalCap;

              bool matchesFilter = true;
              if (_filter == 'active') {
                matchesFilter = !budget.isArchived && !budget.isEnded;
              } else if (_filter == 'over') {
                matchesFilter = isOver;
              } else if (_filter == 'ended') {
                matchesFilter = budget.isArchived || budget.isEnded;
              }

              return matchesSearch && matchesFilter;
            }).toList();

            filteredItems.sort((a, b) {
              if (_sortBy == 'month_desc') {
                return b.month.compareTo(a.month);
              } else if (_sortBy == 'month_asc') {
                return a.month.compareTo(b.month);
              } else {
                final limitA = a.totalLimitMinor ?? 0;
                final limitB = b.totalLimitMinor ?? 0;
                return limitB.compareTo(limitA);
              }
            });

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                AppListHeaderBar<String>(
                  searchHint: strings.isPersian
                      ? 'جستجوی بودجه...'
                      : 'Search budgets...',
                  searchQuery: _searchQuery,
                  onSearchChanged: (value) =>
                      setState(() => _searchQuery = value),
                  onSortPressed: () => _showSortSheet(context),
                  hasActiveSort: _sortBy != 'month_desc',
                  filterOptions: [
                    FilterChipOption(
                      label: strings.allCategories,
                      value: 'all',
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'فعال' : 'Active',
                      value: 'active',
                    ),
                    FilterChipOption(
                      label: strings.isPersian
                          ? 'تجاوز از بودجه'
                          : 'Over Budget',
                      value: 'over',
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'پایان یافته' : 'Ended',
                      value: 'ended',
                    ),
                  ],
                  selectedFilter: _filter,
                  onFilterSelected: (value) => setState(() => _filter = value),
                ),
                const SizedBox(height: 16),
                if (filteredItems.isEmpty)
                  DashboardEmptyState(
                    title: strings.noBudgets,
                    description: strings.createFirstBudget,
                    icon: EneftyIcons.note_outline,
                  )
                else
                  for (final budget in filteredItems)
                    BudgetCard(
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
            );
          },
        ),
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
              title: Text(strings.isPersian ? 'جدیدترین ماه' : 'Newest Month'),
              trailing: _sortBy == 'month_desc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'month_desc'),
            ),
            ListTile(
              title: Text(
                strings.isPersian ? 'قدیمی‌ترین ماه' : 'Oldest Month',
              ),
              trailing: _sortBy == 'month_asc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'month_asc'),
            ),
            ListTile(
              title: Text(
                strings.isPersian ? 'بیشترین سقف بودجه' : 'Highest Limit',
              ),
              trailing: _sortBy == 'limit_desc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'limit_desc'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _sortBy = selected);
    }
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
