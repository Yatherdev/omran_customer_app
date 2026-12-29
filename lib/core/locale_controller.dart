import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_failure.dart';

const _localePreferenceKey = 'app_locale';

class LocaleController extends Notifier<Locale> {
  SharedPreferences? _preferences;

  @override
  Locale build() {
    _load();
    AppFailure.useLanguage('ar');
    return const Locale('ar');
  }

  Future<void> _load() async {
    _preferences ??= await SharedPreferences.getInstance();
    final code = _preferences?.getString(_localePreferenceKey);
    state = code == 'en' ? const Locale('en') : const Locale('ar');
    AppFailure.useLanguage(state.languageCode);
  }

  Future<void> setLanguage(String code) async {
    final locale = code == 'en' ? const Locale('en') : const Locale('ar');
    state = locale;
    AppFailure.useLanguage(locale.languageCode);
    _preferences ??= await SharedPreferences.getInstance();
    await _preferences!.setString(_localePreferenceKey, locale.languageCode);
  }

  Future<void> setLocaleFromProfile(String? code) async {
    if (code != 'en' && code != 'ar') return;
    await setLanguage(code!);
  }
}

final localeControllerProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);
