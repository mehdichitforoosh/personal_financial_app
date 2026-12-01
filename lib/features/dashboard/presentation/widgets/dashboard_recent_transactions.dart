import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localizations/app_strings.dart';
import '../../providers/dashboard_providers.dart';
import '../../../transactions/presentation/widgets/recent_transaction_tile.dart';
import 'dashboard_error_state.dart';

class DashboardRecentTransactions extends ConsumerWidget {
  const DashboardRecentTransactions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final recent = ref.watch(recentTransactionsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: Text(
            strings.recentTransactions,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        recent.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => DashboardErrorState(
            title: strings.couldNotLoadTransactions,
            retryLabel: strings.retry,
            message: error.toString(),
            onRetry: () => ref.invalidate(recentTransactionsProvider),
          ),
          data: (items) => Card(
            clipBehavior: Clip.antiAlias,
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          strings.noTransactions,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.addFirstTransaction,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (final item in items)
                        RecentTransactionTile(transaction: item),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
