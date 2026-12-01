import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../../core/dates/calendar_system.dart';
import '../../../core/storage/database/database_helper.dart';
import '../../../core/storage/database/tables/app_setting_table.dart';
import '../../../core/money/currency_precision.dart';
import '../domain/app_preferences.dart';
import '../domain/settings_repository.dart';

class SqliteSettingsRepository implements SettingsRepository {
  const SqliteSettingsRepository(this._databaseHelper);

  final DatabaseHelper _databaseHelper;

  @override
  Future<AppPreferences> getPreferences() async {
    final database = await _databaseHelper.db;
    final rows = await database.query(AppSettingTable.tableName);
    final values = {
      for (final row in rows)
        row[AppSettingTable.key]! as String:
            row[AppSettingTable.value]! as String,
    };

    return AppPreferences(
      languageCode: _supportedLanguage(values['language_code']),
      theme: AppThemePreference.fromStorage(values['theme_mode']),
      baseCurrencyCode:
          isSupportedCurrencyCode(values['base_currency_code'] ?? '')
          ? values['base_currency_code']!
          : 'IRR',
      calendarSystem: CalendarSystem.fromStorage(values['calendar_system']),
    );
  }

  @override
  Future<void> savePreferences(AppPreferences preferences) async {
    if (preferences.languageCode != 'fa' && preferences.languageCode != 'en') {
      throw ArgumentError.value(preferences.languageCode, 'languageCode');
    }
    if (!isSupportedCurrencyCode(preferences.baseCurrencyCode)) {
      throw ArgumentError.value(
        preferences.baseCurrencyCode,
        'baseCurrencyCode',
      );
    }

    final database = await _databaseHelper.db;
    final timestamp = DateTime.now().toUtc().toIso8601String();
    final batch = database.batch();
    final values = {
      'language_code': preferences.languageCode,
      'theme_mode': preferences.theme.storageValue,
      'base_currency_code': preferences.baseCurrencyCode,
      'calendar_system': preferences.calendarSystem.storageValue,
    };
    for (final entry in values.entries) {
      batch.insert(AppSettingTable.tableName, {
        AppSettingTable.key: entry.key,
        AppSettingTable.value: entry.value,
        AppSettingTable.updatedAt: timestamp,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  String _supportedLanguage(String? languageCode) {
    return languageCode == 'en' ? 'en' : 'fa';
  }
}
