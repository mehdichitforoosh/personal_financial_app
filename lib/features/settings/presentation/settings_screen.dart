import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:enefty_icons/enefty_icons.dart';

import '../../../core/localizations/app_strings.dart';
import '../../../core/money/currency_precision.dart';
import '../../../core/dates/calendar_system.dart';
import '../domain/app_preferences.dart';
import '../providers/settings_providers.dart';
import 'widgets/preference_choice_chips.dart';
import 'widgets/settings_error_view.dart';
import 'widgets/settings_preference_tile.dart';
import 'widgets/settings_section_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final preferences = ref.watch(appPreferencesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: preferences.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => SettingsErrorView(
          message: '${strings.settingsLoadError} $error',
          retryLabel: strings.retry,
          onRetry: () => ref.invalidate(appPreferencesProvider),
        ),
        data: (value) => _SettingsContent(
          preferences: value,
          onLanguageChanged: (language) => _update(
            context,
            ref,
            () =>
                ref.read(appPreferencesProvider.notifier).setLanguage(language),
          ),
          onThemeChanged: (theme) => _update(
            context,
            ref,
            () => ref.read(appPreferencesProvider.notifier).setTheme(theme),
          ),
          onCurrencyChanged: (currency) => _update(
            context,
            ref,
            () => ref
                .read(appPreferencesProvider.notifier)
                .setBaseCurrency(currency),
          ),
          onCalendarChanged: (calendar) => _update(
            context,
            ref,
            () => ref
                .read(appPreferencesProvider.notifier)
                .setCalendarSystem(calendar),
          ),
        ),
      ),
    );
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() update,
  ) async {
    final strings = AppStrings.of(context);
    try {
      await update();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${strings.settingsSaveError} $error')),
      );
    }
  }
}

class _SettingsContent extends StatelessWidget {
  const _SettingsContent({
    required this.preferences,
    required this.onLanguageChanged,
    required this.onThemeChanged,
    required this.onCurrencyChanged,
    required this.onCalendarChanged,
  });

  final AppPreferences preferences;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<AppThemePreference> onThemeChanged;
  final ValueChanged<String> onCurrencyChanged;
  final ValueChanged<CalendarSystem> onCalendarChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        SettingsSectionCard(
          title: strings.appearance,
          children: [
            SettingsPreferenceTile(
              icon: EneftyIcons.translate_outline,
              title: strings.language,
              subtitle: strings.isPersian ? strings.persian : strings.english,
              child: PreferenceChoiceChips<String>(
                values: const ['fa', 'en'],
                selectedValue: preferences.languageCode,
                labelFor: (value) =>
                    value == 'fa' ? strings.persian : strings.english,
                onSelected: onLanguageChanged,
              ),
            ),
            SettingsPreferenceTile(
              icon: EneftyIcons.moon_outline,
              title: strings.theme,
              subtitle: _themeLabel(strings, preferences.theme),
              child: PreferenceChoiceChips<AppThemePreference>(
                values: AppThemePreference.values,
                selectedValue: preferences.theme,
                labelFor: (value) => _themeLabel(strings, value),
                onSelected: onThemeChanged,
              ),
            ),
          ],
        ),
        SettingsSectionCard(
          title: strings.financialPreferences,
          children: [
            SettingsPreferenceTile(
              icon: EneftyIcons.calendar_2_outline,
              title: strings.calendarSystem,
              subtitle: strings.calendarSystemDescription,
              child: PreferenceChoiceChips<CalendarSystem>(
                values: CalendarSystem.values,
                selectedValue: preferences.calendarSystem,
                labelFor: (value) => value == CalendarSystem.shamsi
                    ? strings.shamsiCalendar
                    : strings.gregorianCalendar,
                onSelected: onCalendarChanged,
              ),
            ),
            SettingsPreferenceTile(
              icon: EneftyIcons.money_change_outline,
              title: strings.baseCurrency,
              subtitle: strings.baseCurrencyDescription,
              child: DropdownButtonFormField<String>(
                initialValue: preferences.baseCurrencyCode,
                isExpanded: true,
                decoration: const InputDecoration(),
                items: supportedCurrencyCodes
                    .map(
                      (code) => DropdownMenuItem(
                        value: code,
                        child: Text('${strings.currencyName(code)} ($code)'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    onCurrencyChanged(value);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _themeLabel(AppStrings strings, AppThemePreference theme) {
    return switch (theme) {
      AppThemePreference.system => strings.systemTheme,
      AppThemePreference.light => strings.lightTheme,
      AppThemePreference.dark => strings.darkTheme,
    };
  }
}
