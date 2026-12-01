import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_account_repository.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/account_history_entry.dart';
import '../domain/archive_account.dart';
import '../domain/create_account.dart';
import '../domain/update_account.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return SqliteAccountRepository(DatabaseHelper.instance);
});

final createAccountProvider = Provider<CreateAccount>((ref) {
  return CreateAccount(ref.watch(accountRepositoryProvider));
});

final updateAccountProvider = Provider<UpdateAccount>((ref) {
  return UpdateAccount(ref.watch(accountRepositoryProvider));
});

final archiveAccountProvider = Provider<ArchiveAccount>((ref) {
  return ArchiveAccount(ref.watch(accountRepositoryProvider));
});

final accountsProvider = FutureProvider<List<Account>>((ref) {
  return ref.watch(accountRepositoryProvider).getAccounts();
});

final accountProvider = FutureProvider.family<Account?, String>((ref, id) {
  return ref.watch(accountRepositoryProvider).getAccountById(id);
});

final accountHistoryProvider =
    FutureProvider.family<List<AccountHistoryEntry>, String>((ref, id) {
      return ref.watch(accountRepositoryProvider).getAccountHistory(id);
    });
