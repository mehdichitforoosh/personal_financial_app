import 'account.dart';

abstract interface class AccountRepository {
  Future<void> createAccount(Account account);

  Future<List<Account>> getAccounts();
}
