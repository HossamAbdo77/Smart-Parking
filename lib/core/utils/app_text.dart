import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_language.dart';

/// Global language — defaults to Arabic.
final languageProvider = StateProvider<AppLanguage>((ref) => AppLanguage.ar);

/// Global theme mode — defaults to dark.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

/// Simple translation helper.
String t({
  required AppLanguage language,
  required String ar,
  required String en,
}) {
  return language == AppLanguage.ar ? ar : en;
}
