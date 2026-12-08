import 'account.dart';
import 'account_history_entry.dart';

abstract interface class AccountRepository {
  Future<void> createAccount(Account account);

  Future<List<Account>> getAccounts();

  Future<Account?> getAccountById(String id);

  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
    String? accountNumber,
  });

  Future<void> archiveAccount(String id);

  Future<List<AccountHistoryEntry>> getAccountHistory(
    String accountId, {
    int limit = 100,
    int offset = 0,
  });
}
