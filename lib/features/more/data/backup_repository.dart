import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/storage/database/database_helper.dart';

abstract interface class BackupRepository {
  Future<Uint8List> createBackup(String passphrase);

  Future<void> restoreBackup(Uint8List archive, String passphrase);
}

class SqliteBackupRepository implements BackupRepository {
  SqliteBackupRepository(this._databaseHelper);

  static const int formatVersion = 1;
  static const int schemaVersion = DatabaseHelper.schemaVersion;
  static const int pbkdf2Iterations = 310000;
  static const int _minimumIterations = 210000;
  static const int _maximumIterations = 1000000;
  static const int _maximumArchiveBytes = 100 * 1024 * 1024;
  static const String _formatId = 'personal-finance-backup';
  static const String _cipherName = 'AES-256-GCM';
  static const String _kdfName = 'PBKDF2-HMAC-SHA256';

  static const List<String> _tableNames = [
    'currencies',
    'accounts',
    'categories',
    'transactions',
    'ledger_entries',
    'transfers',
    'transaction_splits',
    'app_settings',
    'budgets',
    'budget_categories',
    'assets',
    'holdings',
    'asset_valuations',
  ];

  static const List<String> _deleteOrder = [
    'transaction_splits',
    'ledger_entries',
    'transactions',
    'transfers',
    'budget_categories',
    'budgets',
    'holdings',
    'asset_valuations',
    'assets',
    'accounts',
    'categories',
    'currencies',
    'app_settings',
  ];

  static const List<String> _insertOrder = [
    'currencies',
    'categories',
    'accounts',
    'transfers',
    'transactions',
    'ledger_entries',
    'transaction_splits',
    'app_settings',
    'budgets',
    'budget_categories',
    'assets',
    'holdings',
    'asset_valuations',
  ];

  final DatabaseHelper _databaseHelper;
  final AesGcm _cipher = AesGcm.with256bits();
  @override
  Future<Uint8List> createBackup(String passphrase) async {
    _validatePassphrase(passphrase);
    final database = await _databaseHelper.db;
    final tableData = <String, List<Map<String, Object?>>>{};
    final rowCounts = <String, int>{};
    await database.transaction((transaction) async {
      for (final table in _tableNames) {
        final rows = await transaction.query(table);
        tableData[table] = rows;
        rowCounts[table] = rows.length;
      }
    });

    final manifest = <String, Object?>{
      'format_version': formatVersion,
      'schema_version': schemaVersion,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'table_row_counts': rowCounts,
      'integrity_sha256': _checksum(tableData),
      'attachments': {'status': 'omitted', 'items': <Object?>[]},
    };
    final plaintext = Uint8List.fromList(
      utf8.encode(jsonEncode({'manifest': manifest, 'tables': tableData})),
    );
    final random = math.Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final nonce = List<int>.generate(12, (_) => random.nextInt(256));
    final header = _header(
      salt: base64Encode(salt),
      nonce: base64Encode(nonce),
      iterations: pbkdf2Iterations,
    );
    final key = await _deriveKey(passphrase, salt, pbkdf2Iterations);
    final box = await _cipher.encrypt(
      plaintext,
      secretKey: key,
      nonce: nonce,
      aad: utf8.encode(jsonEncode(header)),
    );
    final archive = <String, Object?>{
      ...header,
      'ciphertext': base64Encode([...box.cipherText, ...box.mac.bytes]),
    };
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(archive)));
    if (bytes.length > _maximumArchiveBytes) {
      throw const BackupException('The backup is too large to export.');
    }
    return bytes;
  }

  @override
  Future<void> restoreBackup(Uint8List archive, String passphrase) async {
    _validatePassphrase(passphrase);
    if (archive.isEmpty || archive.length > _maximumArchiveBytes) {
      throw const BackupException('The backup file is empty or too large.');
    }
    final tables = await _decryptAndValidate(archive, passphrase);
    final database = await _databaseHelper.db;
    await database.transaction((transaction) async {
      for (final table in _deleteOrder) {
        await transaction.delete(table);
      }
      for (final table in _insertOrder) {
        for (final row in tables[table]!) {
          await transaction.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
      final violations = await transaction.rawQuery('PRAGMA foreign_key_check');
      if (violations.isNotEmpty) {
        throw const BackupException(
          'The backup contains invalid related records.',
        );
      }
    });
  }

  Future<Map<String, List<Map<String, Object?>>>> _decryptAndValidate(
    Uint8List archive,
    String passphrase,
  ) async {
    final Map<String, dynamic> document;
    try {
      final decoded = jsonDecode(utf8.decode(archive));
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException('The backup file format is invalid.');
      }
      document = decoded;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('The backup file is not valid JSON.');
    }

    const headerKeys = {
      'format',
      'format_version',
      'cipher',
      'kdf',
      'iterations',
      'salt',
      'nonce',
      'ciphertext',
    };
    if (document.keys.toSet().difference(headerKeys).isNotEmpty ||
        document.keys.toSet().containsAll(headerKeys) == false) {
      throw const BackupException('The backup header is incomplete.');
    }
    final header = <String, Object?>{
      'format': document['format'],
      'format_version': document['format_version'],
      'cipher': document['cipher'],
      'kdf': document['kdf'],
      'iterations': document['iterations'],
      'salt': document['salt'],
      'nonce': document['nonce'],
    };
    if (header['format'] != _formatId ||
        header['format_version'] != formatVersion) {
      throw const BackupException('This backup format version is unsupported.');
    }
    if (header['cipher'] != _cipherName || header['kdf'] != _kdfName) {
      throw const BackupException(
        'The backup encryption settings are invalid.',
      );
    }
    final iterations = header['iterations'];
    if (iterations is! int ||
        iterations < _minimumIterations ||
        iterations > _maximumIterations) {
      throw const BackupException(
        'The backup key-derivation settings are invalid.',
      );
    }

    final List<int> salt;
    final List<int> nonce;
    final List<int> ciphertext;
    try {
      salt = base64Decode(header['salt']! as String);
      nonce = base64Decode(header['nonce']! as String);
      ciphertext = base64Decode(document['ciphertext']! as String);
    } catch (_) {
      throw const BackupException('The backup encryption data is malformed.');
    }
    if (salt.length != 16 || nonce.length != 12 || ciphertext.length < 16) {
      throw const BackupException('The backup encryption data is malformed.');
    }
    final SecretKey key;
    try {
      key = await _deriveKey(passphrase, salt, iterations);
    } catch (_) {
      throw const BackupException('Could not derive the backup key.');
    }
    final Uint8List plaintext;
    try {
      final box = SecretBox(
        ciphertext.sublist(0, ciphertext.length - 16),
        nonce: nonce,
        mac: Mac(ciphertext.sublist(ciphertext.length - 16)),
      );
      plaintext = Uint8List.fromList(
        await _cipher.decrypt(
          box,
          secretKey: key,
          aad: utf8.encode(jsonEncode(header)),
        ),
      );
    } catch (_) {
      throw const BackupException(
        'The passphrase is incorrect or the backup is damaged.',
      );
    }

    final Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(utf8.decode(plaintext));
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException('The backup contents are invalid.');
      }
      payload = decoded;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('The backup contents are invalid.');
    }
    if (payload.keys.toSet().difference({'manifest', 'tables'}).isNotEmpty ||
        payload.keys.toSet().length != 2) {
      throw const BackupException('The backup contents are incomplete.');
    }
    final manifest = payload['manifest'];
    final rawTables = payload['tables'];
    if (manifest is! Map<String, dynamic> ||
        rawTables is! Map<String, dynamic>) {
      throw const BackupException('The backup manifest is invalid.');
    }
    if (manifest['format_version'] != formatVersion ||
        manifest['schema_version'] != schemaVersion) {
      throw const BackupException(
        'The backup was created for an incompatible app schema.',
      );
    }
    final attachments = manifest['attachments'];
    if (attachments is! Map<String, dynamic> ||
        attachments['status'] != 'omitted' ||
        attachments['items'] is! List ||
        (attachments['items'] as List).isNotEmpty) {
      throw const BackupException('The backup attachment manifest is invalid.');
    }
    if (rawTables.keys.toSet().difference(_tableNames.toSet()).isNotEmpty ||
        rawTables.keys.toSet().length != _tableNames.length) {
      throw const BackupException(
        'The backup does not contain the complete required table set.',
      );
    }

    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _tableNames) {
      final rawRows = rawTables[table];
      if (rawRows is! List) {
        throw BackupException('Table data for $table is invalid.');
      }
      tables[table] = rawRows
          .map((row) {
            if (row is! Map<String, dynamic>) {
              throw BackupException('A row in $table is invalid.');
            }
            return Map<String, Object?>.from(row);
          })
          .toList(growable: false);
    }

    final counts = manifest['table_row_counts'];
    if (counts is! Map<String, dynamic> ||
        counts.keys.toSet().difference(_tableNames.toSet()).isNotEmpty ||
        counts.keys.toSet().length != _tableNames.length) {
      throw const BackupException('The backup row-count manifest is invalid.');
    }
    for (final table in _tableNames) {
      if (counts[table] != tables[table]!.length) {
        throw BackupException('The row count for $table does not match.');
      }
    }
    if (manifest['integrity_sha256'] != _checksum(tables)) {
      throw const BackupException(
        'The backup integrity checksum does not match.',
      );
    }
    final exportedAt = manifest['exported_at'];
    if (exportedAt is! String || DateTime.tryParse(exportedAt) == null) {
      throw const BackupException('The backup export time is invalid.');
    }

    final staging = await _databaseHelper.openValidationDatabase();
    try {
      await _validateAgainstCurrentSchema(staging, tables);
    } finally {
      await staging.close();
    }
    return tables;
  }

  Future<void> _validateAgainstCurrentSchema(
    Database database,
    Map<String, List<Map<String, Object?>>> tables,
  ) async {
    final versionRows = await database.rawQuery('PRAGMA user_version');
    if (versionRows.single.values.single != schemaVersion) {
      throw const BackupException(
        'The current database schema is unavailable.',
      );
    }
    for (final table in _tableNames) {
      final columns = await database.rawQuery('PRAGMA table_info("$table")');
      if (columns.isEmpty) {
        throw BackupException('The current schema is missing $table.');
      }
      final names = columns.map((column) => column['name'] as String).toSet();
      for (final row in tables[table]!) {
        if (row.keys.toSet().length != names.length ||
            row.keys.toSet().difference(names).isNotEmpty ||
            names.difference(row.keys.toSet()).isNotEmpty) {
          throw BackupException('A row in $table has an incompatible shape.');
        }
        for (final column in columns) {
          final name = column['name']! as String;
          final value = row[name];
          final type = (column['type']! as String).toUpperCase();
          final nullable =
              (column['notnull']! as int) == 0 && (column['pk']! as int) == 0;
          if (value == null) {
            if (!nullable) {
              throw BackupException('A required field in $table is missing.');
            }
          } else if (type == 'INTEGER') {
            if (value is! int ||
                value < -9223372036854775808 ||
                value > 9223372036854775807) {
              throw BackupException('An integer field in $table is invalid.');
            }
          } else if (type == 'TEXT' && value is! String) {
            throw BackupException('A text field in $table is invalid.');
          } else if (type != 'TEXT' && type != 'INTEGER') {
            throw BackupException('The schema type for $table is unsupported.');
          }
        }
      }
    }

    await database.transaction((transaction) async {
      for (final table in _deleteOrder) {
        await transaction.delete(table);
      }
      for (final table in _insertOrder) {
        for (final row in tables[table]!) {
          await transaction.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
      final violations = await transaction.rawQuery('PRAGMA foreign_key_check');
      if (violations.isNotEmpty) {
        throw const BackupException(
          'The backup contains invalid related records.',
        );
      }
    });
  }

  Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt,
    int iterations,
  ) {
    return Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(passphrase)), nonce: salt);
  }

  Map<String, Object?> _header({
    required String salt,
    required String nonce,
    required int iterations,
  }) => {
    'format': _formatId,
    'format_version': formatVersion,
    'cipher': _cipherName,
    'kdf': _kdfName,
    'iterations': iterations,
    'salt': salt,
    'nonce': nonce,
  };

  String _checksum(Map<String, List<Map<String, Object?>>> tables) =>
      crypto.sha256.convert(utf8.encode(jsonEncode(tables))).toString();

  void _validatePassphrase(String passphrase) {
    if (passphrase.length < 8) {
      throw const BackupException(
        'Use a passphrase with at least 8 characters.',
      );
    }
  }
}

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}
