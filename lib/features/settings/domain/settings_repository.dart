import 'app_preferences.dart';

abstract interface class SettingsRepository {
  Future<AppPreferences> getPreferences();

  Future<void> savePreferences(AppPreferences preferences);
}
