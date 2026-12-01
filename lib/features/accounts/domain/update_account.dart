import 'account.dart';
import 'account_repository.dart';

class UpdateAccount {
  UpdateAccount(this._repository);

  final AccountRepository _repository;

  Future<void> call({
    required String id,
    required String name,
    required AccountType type,
  }) async {
    final normalizedName = name.trim();
    if (normalizedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Account name cannot be empty.');
    }
    await _repository.updateAccount(id: id, name: normalizedName, type: type);
  }
}
