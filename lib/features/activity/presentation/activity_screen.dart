import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localizations/app_strings.dart';
import '../providers/activity_providers.dart';
import '../../dashboard/presentation/widgets/dashboard_empty_state.dart';
import '../../dashboard/presentation/widgets/dashboard_error_state.dart';
import 'widgets/activity_transaction_list.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final history = ref.watch(transactionHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.activity)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(transactionHistoryProvider.future),
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DashboardErrorState(
                title: strings.couldNotLoadTransactions,
                retryLabel: strings.retry,
                message: error.toString(),
                onRetry: () => ref.invalidate(transactionHistoryProvider),
              ),
            ],
          ),
          data: (items) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (items.isEmpty)
                DashboardEmptyState(
                  title: strings.noTransactions,
                  description: strings.addFirstTransaction,
                )
              else
                ActivityTransactionList(transactions: items),
            ],
          ),
        ),
      ),
    );
  }
}
