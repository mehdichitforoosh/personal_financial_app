import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../domain/monthly_budget.dart';
import '../providers/budget_providers.dart';
import '../../settings/providers/settings_providers.dart';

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
              final matchesSearch = _searchQuery.isEmpty ||
                  monthLabel.contains(_searchQuery.trim().toLowerCase()) ||
                  budget.currencyCode.toLowerCase().contains(_searchQuery.trim().toLowerCase());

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
                      label: strings.isPersian ? 'تجاوز از بودجه' : 'Over Budget',
                      value: 'over',
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'پایان یافته' : 'Ended',
                      value: 'ended',
                    ),
                  ],
                  selectedFilter: _filter,
                  onFilterSelected: (value) =>
                      setState(() => _filter = value),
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
              title: Text(
                strings.isPersian ? 'جدیدترین ماه' : 'Newest Month',
              ),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final monthLabel = formatAppMonth(
      budget.month,
      languageCode: languageCode,
      calendarSystem: calendarSystem,
    );
    final totalCap = budget.totalLimitMinor;
    final actual = budget.totalActualMinor;
    final ratio = totalCap == null || totalCap <= 0
        ? 0.0
        : (actual / totalCap).clamp(0.0, 1.0);

    final isOverBudget = totalCap != null && actual > totalCap;
    final progressColor = isOverBudget
        ? const Color(0xFFEF4444)
        : (ratio > 0.85 ? const Color(0xFFF59E0B) : const Color(0xFF10B981));

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: isDark ? 0.12 : 0.06),
        ),
      ),
      child: Theme(
        data: theme.copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          key: PageStorageKey('budget_${budget.id}'),
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          tilePadding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: progressColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              EneftyIcons.chart_2_outline,
              color: progressColor,
              size: 22,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (budget.isArchived || budget.isEnded) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    budget.isArchived
                        ? strings.archivedBudget
                        : strings.endedBudget,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${strings.spent}: ${_money(actual, budget.currencyCode, languageCode)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalCap == null
                          ? strings.uncapped
                          : '${strings.remaining}: ${_money(totalCap - actual, budget.currencyCode, languageCode)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isOverBudget
                            ? const Color(0xFFEF4444)
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                if (totalCap != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 7,
                      backgroundColor: progressColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                    ),
                  ),
                ],
              ],
            ),
          ),
          children: [
            Divider(height: 20, color: theme.dividerColor.withValues(alpha: 0.08)),
            if (totalCap != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        strings.totalLimit,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _money(totalCap, budget.currencyCode, languageCode),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (budget.categoryActuals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  strings.noCategoriesForType,
                  style: theme.textTheme.bodySmall,
                ),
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
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
            ),
            if (onEdit != null || onArchive != null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (onEdit != null)
                    OutlinedButton.icon(
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(EneftyIcons.edit_2_outline, size: 16),
                      label: Text(strings.editBudget),
                    ),
                  if (onEdit != null && onArchive != null)
                    const SizedBox(width: 8),
                  if (onArchive != null)
                    OutlinedButton.icon(
                      onPressed: onArchive,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                        visualDensity: VisualDensity.compact,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(EneftyIcons.archive_outline, size: 16),
                      label: Text(strings.archiveBudget),
                    ),
                ],
              ),
            ],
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
    final actual = category.actualMinor;
    final ratio = cap == null || cap == 0
        ? 0.0
        : (actual / cap).clamp(0.0, 1.0);
    final isOver = cap != null && actual > cap;
    final progressColor = isOver
        ? const Color(0xFFEF4444)
        : (ratio > 0.85 ? const Color(0xFFF59E0B) : const Color(0xFF10B981));

    final remainder = cap == null
        ? strings.uncapped
        : '${strings.remaining}: ${MoneyFormatter.format(amountMinor: cap - actual, currencyCode: currencyCode, languageCode: language)}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  category.nameFor(language),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  remainder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 12,
                    color: isOver
                        ? const Color(0xFFEF4444)
                        : Theme.of(context).textTheme.bodySmall?.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${strings.spent}: ${MoneyFormatter.format(amountMinor: actual, currencyCode: currencyCode, languageCode: language)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (cap != null) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${strings.totalLimit}: ${MoneyFormatter.format(amountMinor: cap, currencyCode: currencyCode, languageCode: language)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ],
          ),
          if (cap != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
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
}
