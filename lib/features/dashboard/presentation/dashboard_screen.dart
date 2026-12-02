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
import 'widgets/dashboard_quick_action_bar.dart';
import 'widgets/dashboard_quick_add_button.dart';
import 'widgets/dashboard_recent_transactions.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final accounts = ref.watch(accountsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              ref.refresh(accountsProvider.future),
              ref.refresh(dashboardReportProvider.future),
              ref.refresh(currentMonthBudgetsProvider.future),
            ]);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
            children: [
              // Top Hero Card & Account Stack
              accounts.when(
                loading: () => const Card(
                  child: SizedBox(
                    height: 240,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (error, stackTrace) => DashboardErrorState(
                  title: strings.couldNotLoadAccounts,
                  retryLabel: strings.retry,
                  message: error.toString(),
                  onRetry: () => ref.invalidate(accountsProvider),
                ),
                data: (items) => DashboardAccountsSection(accounts: items),
              ),

              // Quick Action Bar ([Deposit] [Transfer] [Withdraw])
              const DashboardQuickActionBar(),

              // Recent Transactions
              const DashboardRecentTransactions(),

              const SizedBox(height: 16),

              // Monthly Budget Progress
              const DashboardBudgetProgress(),

              const SizedBox(height: 16),

              // Monthly Cash Flow & Analytics Summary
              const DashboardMonthlySummary(),
            ],
          ),
        ),
      ),
      floatingActionButton: const DashboardQuickAddButton(),
    );
  }
}
