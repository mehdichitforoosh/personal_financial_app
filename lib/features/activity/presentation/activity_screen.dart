import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../../core/localizations/app_strings.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers/account_providers.dart';
import '../../transactions/domain/financial_transaction.dart';
import '../../transactions/domain/transaction_category.dart';
import '../../transactions/domain/transaction_kind.dart';
import 'activity_strings.dart';
import '../providers/activity_providers.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../../settings/providers/settings_providers.dart';
import 'widgets/activity_transaction_list.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const _pageSize = 100;
  final _queryController = TextEditingController();
  final _minimumController = TextEditingController();
  final _maximumController = TextEditingController();
  TransactionKind? _kind;
  String? _accountId;
  String? _categoryId;
  String? _currencyCode;
  DateTime? _fromDate;
  DateTime? _toDate;
  TransactionHistoryFilter _activeFilter = const TransactionHistoryFilter(
    limit: _pageSize,
  );
  final List<RecentTransaction> _additionalItems = [];
  bool _isLoadingMore = false;
  bool _hasMore = true;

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
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    final history = ref.watch(
      filteredTransactionHistoryProvider(_activeFilter),
    );
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(allTransactionCategoriesProvider);

    final hasAdvancedFilters = _accountId != null ||
        _categoryId != null ||
        _currencyCode != null ||
        _fromDate != null ||
        _toDate != null ||
        _minimumController.text.isNotEmpty ||
        _maximumController.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(strings.activity)),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _additionalItems.clear();
            _hasMore = true;
          });
          ref.invalidate(filteredTransactionHistoryProvider);
          await ref
              .refresh(filteredTransactionHistoryProvider(_activeFilter).future)
              .then<void>((_) {});
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            AppListHeaderBar<TransactionKind?>(
              searchHint: strings.isPersian
                  ? 'جستجوی تراکنش...'
                  : 'Search transactions...',
              searchQuery: _queryController.text,
              onSearchChanged: (value) {
                _queryController.text = value;
                _applyFilters(strings);
              },
              onSortPressed: () => _showAdvancedFiltersSheet(
                strings,
                accounts,
                categories,
                calendarSystem,
              ),
              hasActiveSort: hasAdvancedFilters,
              filterOptions: [
                FilterChipOption(
                  label: strings.allTransactions,
                  value: null,
                ),
                FilterChipOption(
                  label: strings.expense,
                  value: TransactionKind.expense,
                ),
                FilterChipOption(
                  label: strings.income,
                  value: TransactionKind.income,
                ),
                FilterChipOption(
                  label: strings.transfers,
                  value: TransactionKind.transfer,
                ),
              ],
              selectedFilter: _kind,
              onFilterSelected: (value) {
                setState(() => _kind = value);
                _applyFilters(strings);
              },
            ),
            const SizedBox(height: 16),
            history.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => DashboardErrorState(
                title: strings.couldNotLoadTransactions,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(
                  filteredTransactionHistoryProvider(_activeFilter),
                ),
              ),
              data: (items) {
                final allItems = [...items, ..._additionalItems];
                if (_additionalItems.isEmpty) {
                  _hasMore = items.length == _pageSize;
                }
                if (allItems.isEmpty) {
                  return DashboardEmptyState(
                    title: strings.noMatchingTransactions,
                    description: strings.addFirstTransaction,
                    icon: EneftyIcons.activity_outline,
                  );
                }
                return Column(
                  children: [
                    ActivityTransactionList(
                      transactions: allItems,
                      onCorrect: (id) =>
                          context.push('/transactions/$id/correct'),
                    ),
                    if (_hasMore)
                      TextButton(
                        onPressed: _isLoadingMore ? null : _loadMore,
                        child: _isLoadingMore
                            ? Text(strings.loadingMore)
                            : Text(strings.loadMore),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdvancedFiltersSheet(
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
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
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
                  accounts.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, stack) =>
                        Text('${strings.couldNotLoadAccounts} $error'),
                    data: (values) => DropdownButtonFormField<String>(
                      initialValue: _accountId ?? '',
                      decoration: InputDecoration(labelText: strings.filterAccount),
                      items: [
                        DropdownMenuItem(value: '', child: Text(strings.allAccounts)),
                        for (final account in values)
                          DropdownMenuItem(
                            value: account.id,
                            child: Text(account.name),
                          ),
                      ],
                      onChanged: (value) => setSheetState(
                        () => _accountId =
                            value == null || value.isEmpty ? null : value,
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
                      decoration: InputDecoration(labelText: strings.filterCategory),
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
                                Localizations.localeOf(context).languageCode,
                              ),
                            ),
                          ),
                      ],
                      onChanged: (value) => setSheetState(
                        () => _categoryId =
                            value == null || value.isEmpty ? null : value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _currencyCode ?? '',
                    decoration: InputDecoration(labelText: strings.filterCurrency),
                    items: [
                      DropdownMenuItem(value: '', child: Text(strings.allTransactions)),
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
                          keyboardType: const TextInputType.numberWithOptions(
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
                          keyboardType: const TextInputType.numberWithOptions(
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

  void _clearFilters() {
    setState(() {
      _queryController.clear();
      _minimumController.clear();
      _maximumController.clear();
      _kind = null;
      _accountId = null;
      _categoryId = null;
      _currencyCode = null;
      _fromDate = null;
      _toDate = null;
      _activeFilter = const TransactionHistoryFilter(limit: _pageSize);
      _additionalItems.clear();
      _hasMore = true;
    });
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
      _additionalItems.clear();
      _hasMore = true;
      _activeFilter = TransactionHistoryFilter(
        query: _queryController.text.trim().isEmpty
            ? null
            : _queryController.text.trim(),
        kind: _kind,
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadMore() async {
    setState(() => _isLoadingMore = true);
    try {
      final nextFilter = TransactionHistoryFilter(
        query: _activeFilter.query,
        kind: _activeFilter.kind,
        accountId: _activeFilter.accountId,
        categoryId: _activeFilter.categoryId,
        currencyCode: _activeFilter.currencyCode,
        fromDate: _activeFilter.fromDate,
        toDate: _activeFilter.toDate,
        minimumAmountMinor: _activeFilter.minimumAmountMinor,
        maximumAmountMinor: _activeFilter.maximumAmountMinor,
        limit: _pageSize,
        offset: _pageSize + _additionalItems.length,
      );
      final page = await ref.read(
        filteredTransactionHistoryProvider(nextFilter).future,
      );
      if (!mounted) return;
      setState(() {
        _additionalItems.addAll(page);
        _hasMore = page.length == _pageSize;
      });
    } catch (error) {
      if (mounted) {
        _showMessage(
          '${AppStrings.of(context).couldNotLoadTransactions} $error',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }
}
