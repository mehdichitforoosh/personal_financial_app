import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/localizations/persian_localizations.dart';
import 'features/settings/domain/app_preferences.dart';
import 'features/settings/providers/settings_providers.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';

class FinanceApp extends ConsumerWidget {
  const FinanceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences =
        ref.watch(appPreferencesProvider).asData?.value ??
        const AppPreferences();
    return MaterialApp.router(
      title: 'My Finance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightFor(preferences.languageCode),
      darkTheme: AppTheme.darkFor(preferences.languageCode),
      themeMode: switch (preferences.theme) {
        AppThemePreference.system => ThemeMode.system,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
      },
      locale: Locale(
        preferences.languageCode,
        preferences.languageCode == 'fa' ? 'IR' : null,
      ),
      supportedLocales: const [Locale('fa', 'IR'), Locale('en')],
      localizationsDelegates: const [
        CustomPersianMaterialLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
