import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/features/accounts/data/sqlite_account_repository.dart';
import 'package:personal_financial_app/features/accounts/domain/account.dart';
import 'package:personal_financial_app/features/accounts/domain/create_account.dart';
import 'package:personal_financial_app/features/more/data/backup_repository.dart';

void main() {
  final helper = DatabaseHelper.instance;
  late SqliteAccountRepository accounts;
  late SqliteBackupRepository backups;

  setUp(() async {
    await helper.initialize(inMemory: true);
    accounts = SqliteAccountRepository(helper);
    backups = SqliteBackupRepository(helper);
    await CreateAccount(accounts)(
      name: 'Original account',
      type: AccountType.bank,
      currencyCode: 'IRR',
      openingBalanceMinor: 12500,
      openingBalanceDate: DateTime(2026, 1, 1),
    );
  });

  tearDown(() async => helper.close());

  test('encrypted backup restores the complete database snapshot', () async {
    final archive = await backups.createBackup('secure passphrase');
    final original = (await accounts.getAccounts()).single;
    await CreateAccount(accounts)(
      name: 'Temporary account',
      type: AccountType.cash,
      currencyCode: 'IRR',
      openingBalanceMinor: 500,
      openingBalanceDate: DateTime(2026, 1, 2),
    );

    await backups.restoreBackup(archive, 'secure passphrase');

    final restored = (await accounts.getAccounts()).single;
    expect(restored.id, original.id);
    expect(restored.name, 'Original account');
    expect(restored.openingBalanceMinor, 12500);
  });

  test('rejects a wrong passphrase without changing live data', () async {
    final archive = await backups.createBackup('secure passphrase');
    await CreateAccount(accounts)(
      name: 'Keep this account',
      type: AccountType.cash,
      currencyCode: 'IRR',
      openingBalanceMinor: 800,
      openingBalanceDate: DateTime(2026, 1, 2),
    );

    await expectLater(
      backups.restoreBackup(archive, 'another passphrase'),
      throwsA(isA<BackupException>()),
    );
    expect(
      (await accounts.getAccounts()).map((account) => account.name),
      containsAll(['Original account', 'Keep this account']),
    );
  });

  test(
    'rolls back a failed live replacement and preserves existing data',
    () async {
      final archive = await backups.createBackup('secure passphrase');
      await CreateAccount(accounts)(
        name: 'Keep this account',
        type: AccountType.cash,
        currencyCode: 'IRR',
        openingBalanceMinor: 800,
        openingBalanceDate: DateTime(2026, 1, 2),
      );
      expect(
        (await accounts.getAccounts()).map((account) => account.name),
        containsAll(['Original account', 'Keep this account']),
      );
      final db = await helper.db;
      await db.execute('''
      CREATE TRIGGER reject_backup_account
      BEFORE INSERT ON accounts
      WHEN NEW.name = 'Original account'
      BEGIN
        SELECT RAISE(ABORT, 'test restore failure');
      END
    ''');

      Object? restoreError;
      try {
        await backups.restoreBackup(archive, 'secure passphrase');
      } catch (error) {
        restoreError = error;
      }
      expect(restoreError, isNotNull, reason: '$restoreError');
      expect(
        (await accounts.getAccounts()).map((account) => account.name),
        containsAll(['Original account', 'Keep this account']),
        reason: 'Restore failure: $restoreError',
      );
    },
  );

  test(
    'rejects malformed or unsupported archives without replacing data',
    () async {
      final archive = await backups.createBackup('secure passphrase');
      final alteredHeader =
          jsonDecode(utf8.decode(archive)) as Map<String, dynamic>
            ..['format_version'] = 999;
      final unsupported = Uint8List.fromList(
        utf8.encode(jsonEncode(alteredHeader)),
      );
      final damaged = Uint8List.fromList([...archive, 0]);

      for (final invalid in [unsupported, damaged, Uint8List(0)]) {
        await expectLater(
          backups.restoreBackup(invalid, 'secure passphrase'),
          throwsA(isA<BackupException>()),
        );
      }

      expect((await accounts.getAccounts()).single.name, 'Original account');
    },
  );

  test('requires a passphrase of at least eight characters', () async {
    await expectLater(
      backups.createBackup('short'),
      throwsA(isA<BackupException>()),
    );
  });
}
