import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../data/sqlite_account_repository.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/create_account.dart';

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  return SqliteAccountRepository(DatabaseHelper.instance);
});

final createAccountProvider = Provider<CreateAccount>((ref) {
  return CreateAccount(ref.watch(accountRepositoryProvider));
});

final accountsProvider = FutureProvider<List<Account>>((ref) {
  return ref.watch(accountRepositoryProvider).getAccounts();
});
