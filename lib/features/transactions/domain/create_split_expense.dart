import 'financial_transaction.dart';
import 'transaction_kind.dart';
import 'create_financial_transaction.dart';

class CreateSplitExpense {
  CreateSplitExpense(this._createTransaction);

  final CreateFinancialTransaction _createTransaction;

  Future<void> call({
    required String accountId,
    required int amountMinor,
    required String currencyCode,
    required DateTime occurredAt,
    required List<TransactionSplit> splits,
    String? payee,
    String? note,
  }) {
    return _createTransaction(
      kind: TransactionKind.expense,
      accountId: accountId,
      categoryId: null,
      amountMinor: amountMinor,
      currencyCode: currencyCode,
      occurredAt: occurredAt,
      payee: payee,
      note: note,
      splits: splits,
    );
  }
}
