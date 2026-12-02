import 'package:uuid/uuid.dart';

import 'transfer.dart';
import 'transfer_repository.dart';

class CreateTransfer {
  CreateTransfer(this._repository);

  final TransferRepository _repository;
  static const Uuid _uuid = Uuid();

  Future<void> call({
    required String sourceAccountId,
    required String destinationAccountId,
    required int amountMinor,
    required String currencyCode,
    required DateTime occurredAt,
    int? destinationAmountMinor,
    String? destinationCurrencyCode,
    String? note,
  }) async {
    if (sourceAccountId.trim().isEmpty || destinationAccountId.trim().isEmpty) {
      throw ArgumentError('Source and destination accounts are required.');
    }
    if (sourceAccountId == destinationAccountId) {
      throw ArgumentError('Source and destination accounts must be different.');
    }
    if (amountMinor <= 0) {
      throw ArgumentError.value(amountMinor, 'amountMinor');
    }
    if (currencyCode.trim().isEmpty) {
      throw ArgumentError.value(currencyCode, 'currencyCode');
    }
    if (destinationAmountMinor != null && destinationAmountMinor <= 0) {
      throw ArgumentError.value(
        destinationAmountMinor,
        'destinationAmountMinor',
      );
    }
    if (destinationCurrencyCode != null &&
        destinationCurrencyCode.trim().isEmpty) {
      throw ArgumentError.value(
        destinationCurrencyCode,
        'destinationCurrencyCode',
      );
    }

    await _repository.create(
      Transfer(
        id: _uuid.v4(),
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amountMinor: amountMinor,
        currencyCode: currencyCode,
        occurredAt: occurredAt,
        destinationAmountMinor: destinationAmountMinor,
        destinationCurrencyCode: destinationCurrencyCode,
        note: _trimOrNull(note),
      ),
    );
  }

  String? _trimOrNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
