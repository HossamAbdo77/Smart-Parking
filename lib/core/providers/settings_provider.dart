import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main.dart');
});

class AppSettings {
  final ThemeMode themeMode;
  final String locale;

  AppSettings({required this.themeMode, required this.locale});

  AppSettings copyWith({ThemeMode? themeMode, String? locale}) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
    );
  }
}

class SettingsNotifier extends Notifier<AppSettings> {
  late SharedPreferences _prefs;

  @override
  AppSettings build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      themeMode: _prefs.getString('kys_theme') == 'light' ? ThemeMode.light : ThemeMode.dark,
      locale: _prefs.getString('kys_lang') ?? 'ar',
    );
  }

  void toggleTheme() {
    final newMode = state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    _prefs.setString('kys_theme', newMode == ThemeMode.light ? 'light' : 'dark');
    state = state.copyWith(themeMode: newMode);
  }

  void toggleLanguage() {
    final newLocale = state.locale == 'ar' ? 'en' : 'ar';
    _prefs.setString('kys_lang', newLocale);
    state = state.copyWith(locale: newLocale);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(() {
  return SettingsNotifier();
});
