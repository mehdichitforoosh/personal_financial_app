import 'package:flutter/material.dart';

import '../../../transactions/domain/financial_transaction.dart';
import '../../../transactions/presentation/widgets/recent_transaction_tile.dart';

class ActivityTransactionList extends StatelessWidget {
  const ActivityTransactionList({
    required this.transactions,
    required this.onCorrect,
    super.key,
  });

  final List<RecentTransaction> transactions;
  final ValueChanged<String> onCorrect;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final transaction in transactions)
            RecentTransactionTile(
              transaction: transaction,
              onCorrect: () => onCorrect(transaction.id),
            ),
        ],
      ),
    );
  }
}
