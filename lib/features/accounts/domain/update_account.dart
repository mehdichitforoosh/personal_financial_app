import 'account.dart';
import 'account_repository.dart';

class UpdateAccount {
  UpdateAccount(this._repository);

  final AccountRepository _repository;

  Future<void> call({
    required String id,
    required String name,
    required AccountType type,
    String? accountNumber,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Account name cannot be empty.');
    }
    final normalizedAccountNumber = accountNumber?.trim();
    await _repository.updateAccount(
      id: id,
      name: normalizedName,
      type: type,
      accountNumber: normalizedAccountNumber?.isEmpty ?? true
          ? null
          : normalizedAccountNumber,
    );
  }
}
