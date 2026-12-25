import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs);

  static const localeKey = 'locale';
  static const themeModeKey = 'theme_mode';
  static const defaultLanguageCode = 'fa';
  static const supportedLocales = [Locale('fa'), Locale('en')];

  final SharedPreferences _prefs;

  static Future<SettingsController> load() async => SettingsController(await SharedPreferences.getInstance());

  Locale get locale => Locale(_prefs.getString(localeKey) ?? defaultLanguageCode);

  ThemeMode get themeMode {
    final stored = _prefs.getString(themeModeKey);
    return ThemeMode.values.firstWhere((mode) => mode.name == stored, orElse: () => ThemeMode.light);
  }

  Future<void> setLocale(Locale locale) async {
    await _prefs.setString(localeKey, locale.languageCode);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(themeModeKey, mode.name);
    notifyListeners();
  }
}
