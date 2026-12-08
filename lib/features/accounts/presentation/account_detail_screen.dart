import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/dates/app_calendar.dart';
import '../../../core/dates/calendar_system.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import '../domain/account.dart';
import '../domain/account_history_entry.dart';
import '../providers/account_providers.dart';
import '../../settings/providers/settings_providers.dart';
import 'widgets/account_history_tile.dart';

class AccountDetailScreen extends ConsumerStatefulWidget {
  const AccountDetailScreen({required this.accountId, super.key});

  final String accountId;

  @override
  ConsumerState<AccountDetailScreen> createState() =>
      _AccountDetailScreenState();
}

class _AccountDetailScreenState extends ConsumerState<AccountDetailScreen> {
  static const _pageSize = 100;
  final List<AccountHistoryEntry> _additionalHistory = [];
  bool _isLoadingMore = false;
  bool _hasMore = true;
  Object? _loadMoreError;

  Future<void> _loadMore() async {
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = null;
    });
    try {
      final nextPage = await ref
          .read(accountRepositoryProvider)
          .getAccountHistory(
            widget.accountId,
            limit: _pageSize,
            offset: _pageSize + _additionalHistory.length,
          );
      if (mounted) {
        setState(() {
          _additionalHistory.addAll(nextPage);
          _hasMore = nextPage.length == _pageSize;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadMoreError = error);
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final accountAsync = ref.watch(accountProvider(widget.accountId));
    final historyAsync = ref.watch(accountHistoryProvider(widget.accountId));
    final calendarSystem =
        ref.watch(appPreferencesProvider).asData?.value.calendarSystem ??
        CalendarSystem.shamsi;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.accountDetails),
        actions: [
          if (accountAsync.asData?.value?.isArchived != true)
            IconButton(
              tooltip: strings.editAccount,
              onPressed: () =>
                  context.push('/accounts/${widget.accountId}/edit'),
              icon: const Icon(EneftyIcons.edit_2_outline),
            ),
        ],
      ),
      body: accountAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _errorState(strings, error),
        data: (account) {
          if (account == null) return _errorState(strings, null);
          final history = historyAsync;
          return RefreshIndicator(
            onRefresh: () async {
              _additionalHistory.clear();
              _hasMore = true;
              await Future.wait([
                ref.refresh(accountProvider(widget.accountId).future),
                ref.refresh(accountHistoryProvider(widget.accountId).future),
              ]);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _AccountOverview(
                  account: account,
                  calendarSystem: calendarSystem,
                ),
                const SizedBox(height: 20),
                Text(
                  strings.accountHistory,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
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
                      accountHistoryProvider(widget.accountId),
                    ),
                  ),
                  data: (firstPage) {
                    final entries = [...firstPage, ..._additionalHistory];
                    if (entries.isEmpty) {
                      return DashboardEmptyState(
                        title: strings.noTransactions,
                        description: strings.accountHistoryEmpty,
                        icon: EneftyIcons.wallet_2_outline,
                      );
                    }
                    return Column(
                      children: [
                        for (final entry in entries)
                          AccountHistoryTile(entry: entry),
                        if (_loadMoreError != null)
                          TextButton(
                            onPressed: _loadMore,
                            child: Text(strings.historyLoadError),
                          ),
                        if (firstPage.length == _pageSize && _hasMore)
                          TextButton(
                            onPressed: _isLoadingMore ? null : _loadMore,
                            child: _isLoadingMore
                                ? const CircularProgressIndicator()
                                : Text(strings.loadMore),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _errorState(AppStrings strings, Object? error) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      DashboardErrorState(
        title: strings.couldNotLoadAccounts,
        retryLabel: strings.retry,
        message: error?.toString() ?? strings.accountNotFound,
        onRetry: () => ref.invalidate(accountProvider(widget.accountId)),
      ),
    ],
  );
}

class _AccountOverview extends StatelessWidget {
  const _AccountOverview({required this.account, required this.calendarSystem});

  final Account account;
  final CalendarSystem calendarSystem;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              account.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${strings.accountTypeName(account.type)} · ${strings.currencyName(account.currencyCode)} (${account.currencyCode})',
            ),
            if (account.accountNumber != null && account.accountNumber!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${strings.accountNumber}: ${account.accountNumber}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (account.isArchived) ...[
              const SizedBox(height: 8),
              Text(strings.archivedAccount),
            ],
            const SizedBox(height: 20),
            Text(strings.currentBalance),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    MoneyFormatter.format(
                      amountMinor: account.currentBalanceMinor,
                      currencyCode: account.currencyCode,
                      languageCode: locale,
                    ),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: account.currentBalanceMinor < 0
                              ? const Color(0xFFEF4444)
                              : null,
                        ),
                  ),
                ),
                if (account.currentBalanceMinor < 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      strings.overdrawn,
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${strings.openingBalanceLabel}: ${MoneyFormatter.format(amountMinor: account.openingBalanceMinor, currencyCode: account.currencyCode, languageCode: locale)}',
            ),
            Text(
              '${strings.openingDate}: ${formatAppDate(account.openingBalanceDate, languageCode: locale, calendarSystem: calendarSystem)}',
            ),
          ],
        ),
      ),
    );
  }
}
