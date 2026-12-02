import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                strings.recentTransactions,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              TextButton(
                onPressed: () => context.go('/activity'),
                child: Text(
                  strings.viewAll,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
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
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            child: items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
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
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      indent: 64,
                      endIndent: 16,
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
                    ),
                    itemBuilder: (context, index) => RecentTransactionTile(
                      transaction: items[index],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
