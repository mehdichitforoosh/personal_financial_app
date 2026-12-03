import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../providers/account_providers.dart';
import '../domain/account.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import 'widgets/accounts_list.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              if (items.isEmpty)
                DashboardEmptyState(
                  title: strings.noAccounts,
                  description: strings.createFirstAccount,
                )
              else
                AccountsList(
                  accounts: items,
                  onEdit: (account) =>
                      context.push('/accounts/${account.id}/edit'),
                  onArchive: (account) =>
                      _confirmArchive(context, ref, account),
                ),
            ],
          ),
        ),
      ),
    );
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
