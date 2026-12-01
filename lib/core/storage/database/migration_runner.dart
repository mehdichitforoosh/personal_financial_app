import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef DatabaseMigration =
    Future<void> Function(Database database, int version);

class MigrationRunner {
  const MigrationRunner(this._migrations);

  final Map<int, DatabaseMigration> _migrations;

  Future<void> create(Database database, {required int version}) async {
    for (var currentVersion = 1; currentVersion <= version; currentVersion++) {
      final migration = _migrations[currentVersion];
      if (migration == null) {
        throw StateError('Database migration $currentVersion is not defined.');
      }
      await migration(database, currentVersion);
    }
  }

  Future<void> upgrade(
    Database database, {
    required int fromVersion,
    required int toVersion,
  }) async {
    for (var version = fromVersion + 1; version <= toVersion; version++) {
      final migration = _migrations[version];
      if (migration == null) {
        throw StateError('Database migration $version is not defined.');
      }
      await migration(database, version);
    }
  }
}
