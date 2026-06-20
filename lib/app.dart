import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/providers/shared_preferences_provider.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_language.dart';
import 'core/utils/app_text.dart';

class KysApp extends ConsumerWidget {
  const KysApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(languageProvider);
    final prefs = ref.watch(sharedPreferencesProvider);

    ref.listen<ThemeMode>(themeModeProvider, (_, next) {
      final value = next == ThemeMode.light ? 'light' : 'dark';
      prefs.setString(AppConstants.prefThemeKey, value);
    });
    ref.listen<AppLanguage>(languageProvider, (_, next) {
      final value = next == AppLanguage.ar ? 'ar' : 'en';
      prefs.setString(AppConstants.prefLanguageKey, value);
    });

    return MaterialApp.router(
      title: 'Smart Parking',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: Locale(language == AppLanguage.ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
    );
  }
}
