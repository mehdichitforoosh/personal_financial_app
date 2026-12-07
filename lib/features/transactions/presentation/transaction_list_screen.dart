import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers/account_providers.dart';
import '../../activity/presentation/activity_strings.dart';
import '../../activity/presentation/widgets/activity_transaction_list.dart';
import '../../activity/providers/activity_providers.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../../settings/providers/settings_providers.dart';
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
  final _minimumController = TextEditingController();
  final _maximumController = TextEditingController();
  String? _accountId;
  String? _categoryId;
  String? _currencyCode;
  DateTime? _fromDate;
  DateTime? _toDate;
  TransactionSortOrder _sortOrder = TransactionSortOrder.newest;
  TransactionHistoryFilter _activeFilter = const TransactionHistoryFilter(
    limit: _pageSize,
  );

  @override
  void initState() {
    super.initState();
    _activeFilter = TransactionHistoryFilter(
      kind: widget.kind,
      limit: _pageSize,
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    _minimumController.dispose();
    _maximumController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isExpense = widget.kind == TransactionKind.expense;
    final title = isExpense ? strings.manageExpenses : strings.manageIncome;
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;

    final historyAsync = ref.watch(filteredTransactionHistoryProvider(_activeFilter));
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(transactionCategoriesProvider(widget.kind));

    final hasAdvancedFilters =
        _accountId != null ||
        _categoryId != null ||
        _currencyCode != null ||
        _fromDate != null ||
        _toDate != null ||
        _minimumController.text.isNotEmpty ||
        _maximumController.text.isNotEmpty ||
        _sortOrder != TransactionSortOrder.newest;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed:
                  () => context.push(
                    isExpense
                        ? '/transactions/new?type=expense'
                        : '/transactions/new?type=income',
                  ),
              icon: const Icon(EneftyIcons.add_outline, size: 18),
              label: Text(isExpense ? strings.addExpense : strings.addIncome),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(filteredTransactionHistoryProvider(_activeFilter));
          unawaited(
            ref.refresh(
              filteredTransactionHistoryProvider(_activeFilter).future,
            ),
          );
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            AppListHeaderBar<void>(
              searchHint: strings.isPersian ? 'جستجو...' : 'Search...',
              searchQuery: _queryController.text,
              onSearchChanged: (value) {
                _queryController.text = value;
                _applyFilters(strings);
              },
              onSortPressed:
                  () => _showFiltersSheet(strings, accounts, categories, calendarSystem),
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
                          filteredTransactionHistoryProvider(_activeFilter),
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
                  final emptyIcon = widget.kind == TransactionKind.income
                      ? EneftyIcons.money_recive_outline
                      : EneftyIcons.money_send_outline;
                  return DashboardEmptyState(
                    title: strings.noTransactions,
                    description: strings.addFirstTransaction,
                    icon: emptyIcon,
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
    );
  }

  Future<void> _showFiltersSheet(
    AppStrings strings,
    AsyncValue<List<Account>> accounts,
    AsyncValue<List<TransactionCategory>> categories,
    CalendarSystem calendarSystem,
  ) async {
    final currencyCodes = const ['IRR', 'USD', 'EUR'];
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
                            strings.filterTransactions,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<TransactionSortOrder>(
                            initialValue: _sortOrder,
                            decoration: InputDecoration(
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
                          const SizedBox(height: 12),
                          accounts.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (error, stack) =>
                                Text('${strings.couldNotLoadAccounts} $error'),
                            data: (values) => DropdownButtonFormField<String>(
                              initialValue: _accountId ?? '',
                              decoration: InputDecoration(
                                labelText: strings.filterAccount,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: '',
                                  child: Text(strings.allAccounts),
                                ),
                                for (final account in values)
                                  DropdownMenuItem(
                                    value: account.id,
                                    child: Text(account.name),
                                  ),
                              ],
                              onChanged: (value) => setSheetState(
                                () => _accountId =
                                    value == null || value.isEmpty
                                        ? null
                                        : value,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          categories.when(
                            loading: () => const LinearProgressIndicator(),
                            error: (error, stack) =>
                                Text('${strings.couldNotLoadCategories} $error'),
                            data: (values) => DropdownButtonFormField<String>(
                              initialValue: _categoryId ?? '',
                              decoration: InputDecoration(
                                labelText: strings.filterCategory,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: '',
                                  child: Text(strings.allCategoriesFilter),
                                ),
                                for (final category in values)
                                  DropdownMenuItem(
                                    value: category.id,
                                    child: Text(
                                      category.nameFor(
                                        Localizations.localeOf(context)
                                            .languageCode,
                                      ),
                                    ),
                                  ),
                              ],
                              onChanged: (value) => setSheetState(
                                () => _categoryId =
                                    value == null || value.isEmpty
                                        ? null
                                        : value,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _currencyCode ?? '',
                            decoration: InputDecoration(
                              labelText: strings.filterCurrency,
                            ),
                            items: [
                              DropdownMenuItem(
                                value: '',
                                child: Text(strings.allTransactions),
                              ),
                              for (final code in currencyCodes)
                                DropdownMenuItem(
                                  value: code,
                                  child: Text(strings.currencyName(code)),
                                ),
                            ],
                            onChanged: (value) => setSheetState(
                              () => _currencyCode =
                                  value == null || value.isEmpty ? null : value,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _minimumController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: strings.filterMinimumAmount,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextField(
                                  controller: _maximumController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: strings.filterMaximumAmount,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await _chooseDateRange(calendarSystem);
                              setSheetState(() {});
                            },
                            icon: const Icon(EneftyIcons.calendar_outline),
                            label: Text(_dateRangeLabel(strings, calendarSystem)),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _applyFilters(strings);
                                  },
                                  child: Text(strings.applyFilters),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed: () {
                                  setSheetState(() => _clearFilters());
                                  Navigator.pop(context);
                                  _applyFilters(strings);
                                },
                                child: Text(strings.clearFilters),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ),
    );
  }

  String _dateRangeLabel(AppStrings strings, CalendarSystem calendarSystem) {
    if (_fromDate == null && _toDate == null) return strings.chooseDateRange;
    final languageCode = Localizations.localeOf(context).languageCode;
    final from = _fromDate == null
        ? '…'
        : formatAppDate(
            _fromDate!,
            languageCode: languageCode,
            calendarSystem: calendarSystem,
          );
    final to = _toDate == null
        ? '…'
        : formatAppDate(
            _toDate!,
            languageCode: languageCode,
            calendarSystem: calendarSystem,
          );
    return '$from — $to';
  }

  Future<void> _chooseDateRange(CalendarSystem calendarSystem) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: _fromDate != null && _toDate != null
          ? DateTimeRange(start: _fromDate!, end: _toDate!)
          : null,
    );
    if (picked != null) {
      setState(() {
        _fromDate = picked.start;
        _toDate = picked.end;
      });
    }
  }

  void _applyFilters(AppStrings strings) {
    final minimumText = _minimumController.text.trim();
    final maximumText = _maximumController.text.trim();
    final currency = _currencyCode ?? 'IRR';

    int? minMinor;
    if (minimumText.isNotEmpty) {
      final parsed = parseLocalizedAmountMinor(
        minimumText,
        scale: minorUnitScaleFor(currency),
      );
      if (parsed == null || parsed < 0) {
        _showMessage(strings.filterAmountInvalid);
        return;
      }
      minMinor = parsed;
    }

    int? maxMinor;
    if (maximumText.isNotEmpty) {
      final parsed = parseLocalizedAmountMinor(
        maximumText,
        scale: minorUnitScaleFor(currency),
      );
      if (parsed == null || parsed < 0) {
        _showMessage(strings.filterAmountInvalid);
        return;
      }
      maxMinor = parsed;
    }

    if (minMinor != null && maxMinor != null && minMinor > maxMinor) {
      _showMessage(strings.filterAmountInvalid);
      return;
    }

    if (_fromDate != null &&
        _toDate != null &&
        _fromDate!.isAfter(_toDate!)) {
      _showMessage(strings.filterAmountInvalid);
      return;
    }

    setState(() {
      _activeFilter = TransactionHistoryFilter(
        kind: widget.kind,
        query: _queryController.text.trim().isEmpty
            ? null
            : _queryController.text.trim(),
        accountId: _accountId,
        categoryId: _categoryId,
        currencyCode: _currencyCode,
        minimumAmountMinor: minMinor,
        maximumAmountMinor: maxMinor,
        fromDate: _fromDate,
        toDate: _toDate,
        limit: _pageSize,
      );
    });
  }

  void _clearFilters() {
    setState(() {
      _queryController.clear();
      _minimumController.clear();
      _maximumController.clear();
      _accountId = null;
      _categoryId = null;
      _currencyCode = null;
      _fromDate = null;
      _toDate = null;
      _sortOrder = TransactionSortOrder.newest;
      _activeFilter = TransactionHistoryFilter(
        kind: widget.kind,
        limit: _pageSize,
      );
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
