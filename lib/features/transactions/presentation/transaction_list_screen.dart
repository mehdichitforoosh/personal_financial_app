import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers/account_providers.dart';
import '../../activity/presentation/activity_strings.dart';
import '../../activity/presentation/widgets/activity_transaction_list.dart';
import '../../activity/providers/activity_providers.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../domain/financial_transaction.dart';
import '../domain/transaction_category.dart';
import '../domain/transaction_kind.dart';
import '../providers/transaction_providers.dart';

enum TransactionSortOrder {
  newest,
  oldest,
  highestAmount,
  lowestAmount,
}

class TransactionListScreen extends ConsumerStatefulWidget {
  const TransactionListScreen({required this.kind, super.key});

  final TransactionKind kind;

  @override
  ConsumerState<TransactionListScreen> createState() =>
      _TransactionListScreenState();
}

class _TransactionListScreenState extends ConsumerState<TransactionListScreen> {
  static const _pageSize = 100;
  final _queryController = TextEditingController();
  String? _accountId;
  String? _categoryId;
  DateTime? _fromDate;
  DateTime? _toDate;
  TransactionSortOrder _sortOrder = TransactionSortOrder.newest;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isExpense = widget.kind == TransactionKind.expense;
    final title = isExpense ? strings.manageExpenses : strings.manageIncome;

    final filter = TransactionHistoryFilter(
      kind: widget.kind,
      query:
          _queryController.text.trim().isEmpty
              ? null
              : _queryController.text.trim(),
      accountId: _accountId,
      categoryId: _categoryId,
      fromDate: _fromDate,
      toDate: _toDate,
      limit: _pageSize,
    );

    final historyAsync = ref.watch(filteredTransactionHistoryProvider(filter));
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(transactionCategoriesProvider(widget.kind));

    final hasAdvancedFilters =
        _accountId != null ||
        _categoryId != null ||
        _fromDate != null ||
        _toDate != null ||
        _sortOrder != TransactionSortOrder.newest;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(filteredTransactionHistoryProvider(filter));
          unawaited(
            ref.refresh(
              filteredTransactionHistoryProvider(filter).future,
            ),
          );
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            AppListHeaderBar<void>(
              searchHint: strings.isPersian ? 'جستجو...' : 'Search...',
              searchQuery: _queryController.text,
              onSearchChanged: (value) {
                setState(() {
                  _queryController.text = value;
                });
              },
              onSortPressed:
                  () => _showFiltersSheet(strings, accounts, categories),
              hasActiveSort: hasAdvancedFilters,
              filterOptions: const [],
              selectedFilter: null,
              onFilterSelected: (_) {},
            ),
            const SizedBox(height: 16),
            historyAsync.when(
              loading:
                  () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              error:
                  (error, stackTrace) => DashboardErrorState(
                    title: strings.couldNotLoadTransactions,
                    retryLabel: strings.retry,
                    message: error.toString(),
                    onRetry:
                        () => ref.invalidate(
                          filteredTransactionHistoryProvider(filter),
                        ),
                  ),
              data: (items) {
                var sortedItems = List<RecentTransaction>.from(items);
                switch (_sortOrder) {
                  case TransactionSortOrder.newest:
                    sortedItems.sort(
                      (a, b) => b.occurredAt.compareTo(a.occurredAt),
                    );
                    break;
                  case TransactionSortOrder.oldest:
                    sortedItems.sort(
                      (a, b) => a.occurredAt.compareTo(b.occurredAt),
                    );
                    break;
                  case TransactionSortOrder.highestAmount:
                    sortedItems.sort(
                      (a, b) => b.amountMinor.compareTo(a.amountMinor),
                    );
                    break;
                  case TransactionSortOrder.lowestAmount:
                    sortedItems.sort(
                      (a, b) => a.amountMinor.compareTo(b.amountMinor),
                    );
                    break;
                }

                if (sortedItems.isEmpty) {
                  return DashboardEmptyState(
                    title: strings.noTransactions,
                    description: strings.addFirstTransaction,
                  );
                }
                return ActivityTransactionList(
                  transactions: sortedItems,
                  onCorrect: (id) => context.push('/transactions/$id/correct'),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            () => context.push(
              isExpense
                  ? '/transactions/new?type=expense'
                  : '/transactions/new?type=income',
            ),
        icon: const Icon(EneftyIcons.add_outline),
        label: Text(isExpense ? strings.expense : strings.income),
      ),
    );
  }

  Future<void> _showFiltersSheet(
    AppStrings strings,
    AsyncValue<List<Account>> accounts,
    AsyncValue<List<TransactionCategory>> categories,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setSheetState) => SafeArea(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 8,
                      bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            strings.sortBy,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<TransactionSortOrder>(
                            initialValue: _sortOrder,
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: strings.sortBy,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: TransactionSortOrder.newest,
                                child: Text(strings.sortNewest),
                              ),
                              DropdownMenuItem(
                                value: TransactionSortOrder.oldest,
                                child: Text(strings.sortOldest),
                              ),
                              DropdownMenuItem(
                                value: TransactionSortOrder.highestAmount,
                                child: Text(strings.sortHighest),
                              ),
                              DropdownMenuItem(
                                value: TransactionSortOrder.lowestAmount,
                                child: Text(strings.sortLowest),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setSheetState(() => _sortOrder = value);
                                setState(() {});
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            strings.accounts,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String?>(
                            initialValue: _accountId,
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: strings.filterAccount,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(strings.allAccounts),
                              ),
                              if (accounts.hasValue)
                                for (final account in accounts.value!)
                                  DropdownMenuItem(
                                    value: account.id,
                                    child: Text(account.name),
                                  ),
                            ],
                            onChanged: (value) {
                              setSheetState(() => _accountId = value);
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            strings.categories,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String?>(
                            initialValue: _categoryId,
                            decoration: InputDecoration(
                              border: const OutlineInputBorder(),
                              labelText: strings.filterCategory,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(strings.allCategoriesFilter),
                              ),
                              if (categories.hasValue)
                                for (final category in categories.value!)
                                  DropdownMenuItem(
                                    value: category.id,
                                    child: Text(
                                      category.nameFor(
                                        Localizations.localeOf(
                                          context,
                                        ).languageCode,
                                      ),
                                    ),
                                  ),
                            ],
                            onChanged: (value) {
                              setSheetState(() => _categoryId = value);
                              setState(() {});
                            },
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(strings.save),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
  }
}
