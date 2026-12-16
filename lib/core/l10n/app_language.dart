import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the app language in one place and restores the user's choice on launch.
class AppLanguage {
  AppLanguage._();

  static final AppLanguage instance = AppLanguage._();
  static const _storageKey = 'app_language';

  final ValueNotifier<Locale> locale = ValueNotifier(const Locale('en'));

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final code = preferences.getString(_storageKey);
    if (code == 'ar') locale.value = const Locale('ar');
  }

  Future<void> change(Locale value) async {
    if (locale.value == value) return;
    locale.value = value;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, value.languageCode);
  }
}
