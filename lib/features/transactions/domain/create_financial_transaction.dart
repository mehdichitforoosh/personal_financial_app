import 'package:uuid/uuid.dart';

import 'financial_transaction.dart';
import 'transaction_kind.dart';
import 'transaction_repository.dart';

class CreateFinancialTransaction {
  CreateFinancialTransaction(this._repository);

  final TransactionRepository _repository;
  static const Uuid _uuid = Uuid();

  Future<void> call({
    required TransactionKind kind,
    required String accountId,
    required String? categoryId,
    required int amountMinor,
    required String currencyCode,
    required DateTime occurredAt,
    String? payee,
    String? note,
    List<TransactionSplit> splits = const [],
  }) async {
    if (accountId.isEmpty) {
      throw ArgumentError('An account is required.');
    }
    if (amountMinor <= 0) {
      throw ArgumentError.value(amountMinor, 'amountMinor');
    }
    if (currencyCode.isEmpty) {
      throw ArgumentError.value(currencyCode, 'currencyCode');
    }
    if (splits.isEmpty) {
      if (categoryId == null || categoryId.isEmpty) {
        throw ArgumentError(
          'A category is required for an unsplit transaction.',
        );
      }
    } else {
      if (kind != TransactionKind.expense || categoryId != null) {
        throw ArgumentError('Only expenses can be split across categories.');
      }
      if (splits.length < 2) {
        throw ArgumentError('A split expense must have at least two splits.');
      }
      var allocated = 0;
      final categories = <String>{};
      for (final split in splits) {
        if (split.categoryId.isEmpty ||
            split.amountMinor <= 0 ||
            !categories.add(split.categoryId) ||
            split.amountMinor > amountMinor - allocated) {
          throw ArgumentError('Split categories and amounts are invalid.');
        }
        allocated += split.amountMinor;
      }
      if (allocated != amountMinor) {
        throw ArgumentError('Split amounts must equal the transaction amount.');
      }
    }

    await _repository.create(
      FinancialTransaction(
        id: _uuid.v4(),
        kind: kind,
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: amountMinor,
        currencyCode: currencyCode,
        occurredAt: occurredAt,
        payee: _trimOrNull(payee),
        note: _trimOrNull(note),
        splits: List.unmodifiable(splits),
      ),
    );
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
