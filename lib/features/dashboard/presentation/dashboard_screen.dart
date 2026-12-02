import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localizations/app_strings.dart';
import '../../accounts/providers/account_providers.dart';
import '../../budgets/providers/budget_providers.dart';
import '../providers/dashboard_providers.dart';
import 'widgets/dashboard_accounts_section.dart';
import 'widgets/dashboard_budget_progress.dart';
import 'widgets/dashboard_error_state.dart';
import 'widgets/dashboard_monthly_summary.dart';
import 'widgets/dashboard_quick_add_button.dart';
import 'widgets/dashboard_recent_transactions.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final accounts = ref.watch(accountsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.dashboard)),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.refresh(accountsProvider.future),
            ref.refresh(dashboardReportProvider.future),
            ref.refresh(currentMonthBudgetsProvider.future),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            Text(
              strings.accounts,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            accounts.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => DashboardErrorState(
                title: strings.couldNotLoadAccounts,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(accountsProvider),
              ),
              data: (items) => DashboardAccountsSection(accounts: items),
            ),
            const SizedBox(height: 24),
            const DashboardMonthlySummary(),
            const SizedBox(height: 24),
            const DashboardBudgetProgress(),
            const SizedBox(height: 12),
            const DashboardRecentTransactions(),
          ],
        ),
      ),
      floatingActionButton: const DashboardQuickAddButton(),
    );
  }
}
