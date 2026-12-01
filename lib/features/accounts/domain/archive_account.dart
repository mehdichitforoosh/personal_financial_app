import 'account_repository.dart';

class ArchiveAccount {
  ArchiveAccount(this._repository);

  final AccountRepository _repository;

  Future<void> call(String id) => _repository.archiveAccount(id);
}
