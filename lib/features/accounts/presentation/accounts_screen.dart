import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/widgets/app_list_header_bar.dart';
import '../providers/account_providers.dart';
import '../domain/account.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import 'widgets/accounts_list.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  AccountType? _filter;
  String _searchQuery = '';
  String _sortBy = 'balance_desc'; // 'balance_desc', 'balance_asc', 'name'

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final accounts = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.accounts),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              onPressed: () => context.push('/accounts/new'),
              icon: const Icon(EneftyIcons.add_outline, size: 18),
              label: Text(strings.addAccount),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(accountsProvider.future),
        child: accounts.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardErrorState(
                title: strings.couldNotLoadAccounts,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(accountsProvider),
              ),
            ],
          ),
          data: (items) {
            final filteredItems = items.where((account) {
              final matchesType = _filter == null || account.type == _filter;
              final name = account.name.toLowerCase();
              final matchesSearch = _searchQuery.isEmpty ||
                  name.contains(_searchQuery.trim().toLowerCase()) ||
                  account.currencyCode.toLowerCase().contains(_searchQuery.trim().toLowerCase());
              return matchesType && matchesSearch;
            }).toList();

            // Sort
            filteredItems.sort((a, b) {
              if (_sortBy == 'balance_desc') {
                return b.currentBalanceMinor.compareTo(a.currentBalanceMinor);
              } else if (_sortBy == 'balance_asc') {
                return a.currentBalanceMinor.compareTo(b.currentBalanceMinor);
              } else {
                return a.name.compareTo(b.name);
              }
            });

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [
                AppListHeaderBar<AccountType?>(
                  searchHint: strings.isPersian
                      ? 'جستجوی حساب...'
                      : 'Search accounts...',
                  searchQuery: _searchQuery,
                  onSearchChanged: (value) =>
                      setState(() => _searchQuery = value),
                  onSortPressed: () => _showSortSheet(context),
                  hasActiveSort: _sortBy != 'balance_desc',
                  filterOptions: [
                    FilterChipOption(
                      label: strings.allCategories,
                      value: null,
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'بانک' : 'Bank',
                      value: AccountType.bank,
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'نقدی' : 'Cash',
                      value: AccountType.cash,
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'پس‌انداز' : 'Savings',
                      value: AccountType.savings,
                    ),
                    FilterChipOption(
                      label: strings.isPersian ? 'کیف پول' : 'Wallet',
                      value: AccountType.wallet,
                    ),
                  ],
                  selectedFilter: _filter,
                  onFilterSelected: (value) =>
                      setState(() => _filter = value),
                ),
                const SizedBox(height: 16),
                if (filteredItems.isEmpty)
                  DashboardEmptyState(
                    title: strings.noAccounts,
                    description: strings.createFirstAccount,
                    icon: EneftyIcons.wallet_2_outline,
                  )
                else
                  AccountsList(
                    accounts: filteredItems,
                    onEdit: (account) =>
                        context.push('/accounts/${account.id}/edit'),
                    onArchive: (account) =>
                        _confirmArchive(context, ref, account),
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
                strings.isPersian ? 'بیشترین موجودی' : 'Highest Balance',
              ),
              trailing: _sortBy == 'balance_desc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'balance_desc'),
            ),
            ListTile(
              title: Text(
                strings.isPersian ? 'کمترین موجودی' : 'Lowest Balance',
              ),
              trailing: _sortBy == 'balance_asc'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'balance_asc'),
            ),
            ListTile(
              title: Text(strings.isPersian ? 'نام حساب' : 'Account Name'),
              trailing: _sortBy == 'name'
                  ? Icon(
                      EneftyIcons.tick_circle_bold,
                      color: Theme.of(context).colorScheme.primary,
                    )
                  : null,
              onTap: () => Navigator.pop(context, 'name'),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _sortBy = selected);
    }
  }

  Future<void> _confirmArchive(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    final strings = AppStrings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.archiveAccount),
        content: Text(strings.archiveAccountConfirmation(account.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.archiveAccount),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(archiveAccountProvider)(account.id);
      ref.invalidate(accountsProvider);
      ref.invalidate(accountProvider(account.id));
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.accountArchived)));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${strings.couldNotSave} $error')),
        );
      }
    }
  }
}
