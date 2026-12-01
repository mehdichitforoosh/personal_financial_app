import 'package:flutter_test/flutter_test.dart';
import 'package:personal_financial_app/core/dates/calendar_system.dart';
import 'package:personal_financial_app/core/storage/database/database_helper.dart';
import 'package:personal_financial_app/features/settings/data/sqlite_settings_repository.dart';
import 'package:personal_financial_app/features/settings/domain/app_preferences.dart';

void main() {
  final databaseHelper = DatabaseHelper.instance;
  late SqliteSettingsRepository repository;

  setUp(() async {
    await databaseHelper.initialize(inMemory: true);
    repository = SqliteSettingsRepository(databaseHelper);
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  test('loads defaults when preferences have not been customized', () async {
    final preferences = await repository.getPreferences();

    expect(preferences.languageCode, 'fa');
    expect(preferences.theme, AppThemePreference.system);
    expect(preferences.baseCurrencyCode, 'IRR');
    expect(preferences.calendarSystem, CalendarSystem.shamsi);
  });

  test('saves and reloads language, theme, currency, and calendar', () async {
    const updated = AppPreferences(
      languageCode: 'en',
      theme: AppThemePreference.dark,
      baseCurrencyCode: 'TOMAN',
      calendarSystem: CalendarSystem.gregorian,
    );

    await repository.savePreferences(updated);
    final loaded = await repository.getPreferences();

    expect(loaded.languageCode, 'en');
    expect(loaded.theme, AppThemePreference.dark);
    expect(loaded.baseCurrencyCode, 'TOMAN');
    expect(loaded.calendarSystem, CalendarSystem.gregorian);
  });

  test('rejects unsupported language and currency preferences', () async {
    await expectLater(
      repository.savePreferences(const AppPreferences(languageCode: 'xx')),
      throwsArgumentError,
    );
    await expectLater(
      repository.savePreferences(
        const AppPreferences(baseCurrencyCode: 'UNKNOWN'),
      ),
      throwsArgumentError,
    );
  });
}
