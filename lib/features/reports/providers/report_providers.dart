import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../transactions/domain/transaction_report.dart';
import '../../transactions/providers/transaction_providers.dart';

final transactionReportProvider =
    FutureProvider.family<TransactionReport, TransactionReportQuery>(
      (ref, query) => ref.watch(transactionRepositoryProvider).getReport(query),
    );
