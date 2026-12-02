import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/money/currency_precision.dart';
import '../../../core/utils/localized_integer.dart';
import '../../../core/localizations/app_strings.dart';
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
  TransactionHistoryFilter _activeFilter = const TransactionHistoryFilter();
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _buildFilters(strings, accounts, categories, calendarSystem),
            const SizedBox(height: 8),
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

  Widget _buildFilters(
    AppStrings strings,
    AsyncValue<List<Account>> accounts,
    AsyncValue<List<TransactionCategory>> categories,
    CalendarSystem calendarSystem,
  ) {
    final currencyCodes = const ['IRR', 'TOMAN', 'USD', 'EUR'];
    return Card(
      child: ExpansionTile(
        leading: const Icon(EneftyIcons.search_normal_outline),
        title: Text(strings.filterTransactions),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            controller: _queryController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyFilters(strings),
            decoration: InputDecoration(
              labelText: strings.searchHint,
              prefixIcon: const Icon(EneftyIcons.search_normal_outline),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _kind?.storageValue ?? '',
            decoration: InputDecoration(labelText: strings.activity),
            items: [
              DropdownMenuItem(value: '', child: Text(strings.allTransactions)),
              DropdownMenuItem(
                value: TransactionKind.income.storageValue,
                child: Text(strings.income),
              ),
              DropdownMenuItem(
                value: TransactionKind.expense.storageValue,
                child: Text(strings.expense),
              ),
            ],
            onChanged: (value) => setState(() {
              _kind = value == 'income'
                  ? TransactionKind.income
                  : value == 'expense'
                  ? TransactionKind.expense
                  : null;
            }),
          ),
          const SizedBox(height: 12),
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
              onChanged: (value) => setState(
                () =>
                    _accountId = value == null || value.isEmpty ? null : value,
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
              onChanged: (value) => setState(
                () =>
                    _categoryId = value == null || value.isEmpty ? null : value,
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
            onChanged: (value) => setState(
              () =>
                  _currencyCode = value == null || value.isEmpty ? null : value,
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
            onPressed: () => _chooseDateRange(calendarSystem),
            icon: const Icon(EneftyIcons.calendar_outline),
            label: Text(_dateRangeLabel(strings, calendarSystem)),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _applyFilters(strings),
                  child: Text(strings.applyFilters),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _clearFilters(),
                child: Text(strings.clearFilters),
              ),
            ],
          ),
        ],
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
    final start = await showAppDatePicker(
      context: context,
      calendarSystem: calendarSystem,
      initialDate: _fromDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (start == null || !mounted) return;
    final end = await showAppDatePicker(
      context: context,
      calendarSystem: calendarSystem,
      initialDate: _toDate != null && !_toDate!.isBefore(start)
          ? _toDate!
          : start,
      firstDate: start,
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (end == null || !mounted) return;
    setState(() {
      _fromDate = DateTime(start.year, start.month, start.day);
      _toDate = DateTime(end.year, end.month, end.day);
    });
  }

  Future<void> _applyFilters(AppStrings strings) async {
    final minimumText = _minimumController.text.trim();
    final maximumText = _maximumController.text.trim();
    final hasAmountFilter = minimumText.isNotEmpty || maximumText.isNotEmpty;
    if (hasAmountFilter && _currencyCode == null) {
      _showMessage(strings.filterAmountNeedsCurrency);
      return;
    }
    final scale = _currencyCode == null ? 0 : minorUnitScaleFor(_currencyCode!);
    final minimum = minimumText.isEmpty
        ? null
        : parseLocalizedAmountMinor(minimumText, scale: scale);
    final maximum = maximumText.isEmpty
        ? null
        : parseLocalizedAmountMinor(maximumText, scale: scale);
    if ((minimumText.isNotEmpty && (minimum == null || minimum < 1)) ||
        (maximumText.isNotEmpty && (maximum == null || maximum < 1)) ||
        (minimum != null && maximum != null && minimum > maximum)) {
      _showMessage(strings.filterAmountInvalid);
      return;
    }
    setState(() {
      _activeFilter = TransactionHistoryFilter(
        query: _queryController.text,
        kind: _kind,
        accountId: _accountId,
        categoryId: _categoryId,
        currencyCode: _currencyCode,
        fromDate: _fromDate,
        toDate: _toDate,
        minimumAmountMinor: minimum,
        maximumAmountMinor: maximum,
        limit: _pageSize,
      );
      _additionalItems.clear();
      _hasMore = true;
    });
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
