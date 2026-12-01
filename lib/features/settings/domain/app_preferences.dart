import '../../../core/dates/calendar_system.dart';

enum AppThemePreference {
  system,
  light,
  dark;

  String get storageValue => name;

  static AppThemePreference fromStorage(String? value) {
    return AppThemePreference.values.firstWhere(
      (preference) => preference.storageValue == value,
      orElse: () => AppThemePreference.system,
    );
  }
}

class AppPreferences {
  const AppPreferences({
    this.languageCode = 'fa',
    this.theme = AppThemePreference.system,
    this.baseCurrencyCode = 'IRR',
    this.calendarSystem = CalendarSystem.shamsi,
  });

  final String languageCode;
  final AppThemePreference theme;
  final String baseCurrencyCode;
  final CalendarSystem calendarSystem;

  AppPreferences copyWith({
    String? languageCode,
    AppThemePreference? theme,
    String? baseCurrencyCode,
    CalendarSystem? calendarSystem,
  }) {
    return AppPreferences(
      languageCode: languageCode ?? this.languageCode,
      theme: theme ?? this.theme,
      baseCurrencyCode: baseCurrencyCode ?? this.baseCurrencyCode,
      calendarSystem: calendarSystem ?? this.calendarSystem,
    );
  }
}
