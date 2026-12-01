import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database/database_helper.dart';
import '../../../core/dates/calendar_system.dart';
import '../data/sqlite_settings_repository.dart';
import '../domain/app_preferences.dart';
import '../domain/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SqliteSettingsRepository(DatabaseHelper.instance);
});

final appPreferencesProvider =
    AsyncNotifierProvider<AppPreferencesController, AppPreferences>(
      AppPreferencesController.new,
    );

class AppPreferencesController extends AsyncNotifier<AppPreferences> {
  @override
  Future<AppPreferences> build() {
    return ref.watch(settingsRepositoryProvider).getPreferences();
  }

  Future<void> setLanguage(String languageCode) {
    return _save((current) => current.copyWith(languageCode: languageCode));
  }

  Future<void> setTheme(AppThemePreference theme) {
    return _save((current) => current.copyWith(theme: theme));
  }

  Future<void> setBaseCurrency(String currencyCode) {
    return _save((current) => current.copyWith(baseCurrencyCode: currencyCode));
  }

  Future<void> setCalendarSystem(CalendarSystem calendarSystem) {
    return _save((current) => current.copyWith(calendarSystem: calendarSystem));
  }

  Future<void> _save(
    AppPreferences Function(AppPreferences current) update,
  ) async {
    final previous = state.asData?.value;
    if (previous == null) {
      throw StateError('App preferences have not finished loading.');
    }

    final updated = update(previous);
    state = AsyncData(updated);
    try {
      await ref.read(settingsRepositoryProvider).savePreferences(updated);
    } catch (_) {
      state = AsyncData(previous);
      rethrow;
    }
  }
}
