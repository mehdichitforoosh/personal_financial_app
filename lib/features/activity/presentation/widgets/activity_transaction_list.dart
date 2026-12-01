import 'package:flutter/material.dart';

import '../../../transactions/domain/financial_transaction.dart';
import '../../../transactions/presentation/widgets/recent_transaction_tile.dart';

class ActivityTransactionList extends StatelessWidget {
  const ActivityTransactionList({required this.transactions, super.key});

  final List<RecentTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final transaction in transactions)
            RecentTransactionTile(transaction: transaction),
        ],
      ),
    );
  }
}
