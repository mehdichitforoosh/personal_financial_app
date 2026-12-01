class AppSettingTable {
  static const tableName = 'app_settings';
  static const key = 'key';
  static const value = 'value';
  static const updatedAt = 'updated_at';

  static const createTable =
      '''
    CREATE TABLE $tableName (
      $key TEXT PRIMARY KEY,
      $value TEXT NOT NULL,
      $updatedAt TEXT NOT NULL
    )
  ''';
}
