import 'package:uuid/uuid.dart';

import 'account.dart';
import 'account_repository.dart';

class CreateAccount {
  CreateAccount(this._repository);

  final AccountRepository _repository;
  static const Uuid _uuid = Uuid();

  Future<void> call({
    required String name,
    required AccountType type,
    required String currencyCode,
    required int openingBalanceMinor,
    DateTime? openingBalanceDate,
    String? accountNumber,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Account name cannot be empty.');
    }
    if (currencyCode.trim().isEmpty) {
      throw ArgumentError.value(
        currencyCode,
        'currencyCode',
        'Currency code cannot be empty.',
      );
    }

    final normalizedAccountNumber = accountNumber?.trim();

    final date = openingBalanceDate ?? DateTime.now();
    await _repository.createAccount(
      Account(
        id: _uuid.v4(),
        name: normalizedName,
        type: type,
        currencyCode: currencyCode,
        openingBalanceMinor: openingBalanceMinor,
        currentBalanceMinor: openingBalanceMinor,
        openingBalanceDate: DateTime(date.year, date.month, date.day),
        accountNumber: normalizedAccountNumber?.isEmpty ?? true
            ? null
            : normalizedAccountNumber,
      ),
    );
  }
}
