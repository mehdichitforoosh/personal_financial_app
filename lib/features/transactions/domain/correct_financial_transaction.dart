import 'package:uuid/uuid.dart';

import 'financial_transaction.dart';
import 'transaction_repository.dart';

class CorrectFinancialTransaction {
  CorrectFinancialTransaction(this._repository);

  final TransactionRepository _repository;
  static const Uuid _uuid = Uuid();

  Future<void> call({
    required String originalTransactionId,
    required FinancialTransaction original,
    required String accountId,
    required String? categoryId,
    required int amountMinor,
    required String currencyCode,
    required DateTime occurredAt,
    String? payee,
    String? note,
    List<TransactionSplit> splits = const [],
  }) async {
    if (originalTransactionId.isEmpty || amountMinor <= 0) {
      throw ArgumentError(
        'A valid original transaction and amount are required.',
      );
    }
    if (accountId.isEmpty || currencyCode.isEmpty) {
      throw ArgumentError('Account and currency are required.');
    }
    if (splits.isEmpty) {
      if (categoryId == null || categoryId.isEmpty) {
        throw ArgumentError(
          'A category is required for an unsplit transaction.',
        );
      }
    } else {
      if (original.kind.storageValue != 'expense' || categoryId != null) {
        throw ArgumentError('Only expenses can have category splits.');
      }
      var allocated = 0;
      final categories = <String>{};
      for (final split in splits) {
        if (split.categoryId.isEmpty ||
            split.amountMinor <= 0 ||
            split.amountMinor > amountMinor - allocated ||
            !categories.add(split.categoryId)) {
          throw ArgumentError('Split categories and amounts are invalid.');
        }
        allocated += split.amountMinor;
      }
      if (splits.length < 2 || allocated != amountMinor) {
        throw ArgumentError('Split amounts must equal the transaction amount.');
      }
    }

    await _repository.correct(
      originalTransactionId,
      FinancialTransaction(
        id: _uuid.v4(),
        kind: original.kind,
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: amountMinor,
        currencyCode: currencyCode,
        occurredAt: occurredAt,
        payee: _trimOrNull(payee),
        note: _trimOrNull(note),
        splits: List.unmodifiable(splits),
        correctionOfTransactionId: originalTransactionId,
      ),
    );
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
