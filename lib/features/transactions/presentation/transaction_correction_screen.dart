import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localizations/app_strings.dart';
import '../providers/transaction_providers.dart';
import 'transaction_form_screen.dart';

class TransactionCorrectionScreen extends ConsumerWidget {
  const TransactionCorrectionScreen({required this.transactionId, super.key});

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final transaction = ref.watch(financialTransactionProvider(transactionId));
    return transaction.when(
      loading: () => Scaffold(
        appBar: AppBar(title: Text(strings.correctTransaction)),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: Text(strings.correctTransaction)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('${strings.couldNotLoadTransactions} $error'),
          ),
        ),
      ),
      data: (value) => value == null
          ? Scaffold(
              appBar: AppBar(title: Text(strings.correctTransaction)),
              body: Center(child: Text(strings.transactionCannotBeCorrected)),
            )
          : TransactionFormScreen(kind: value.kind, originalTransaction: value),
    );
  }
}
