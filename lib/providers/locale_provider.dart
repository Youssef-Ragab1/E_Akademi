import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Locale Provider — Language state management
/// Persists language preference using SharedPreferences
/// ═══════════════════════════════════════════════════════════════════════

class LocaleProvider extends ChangeNotifier {
  static const String _prefKey = 'app_locale';

  Locale _locale = const Locale('en');
  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefKey) ?? 'en';
    _locale = Locale(code);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, locale.languageCode);
  }

  void toggleLanguage() {
    final next = _locale.languageCode == 'en'
        ? const Locale('tr')
        : const Locale('en');
    setLocale(next);
  }

  String get currentLanguageName =>
      _locale.languageCode == 'en' ? 'English' : 'Türkçe';

  String get otherLanguageName =>
      _locale.languageCode == 'en' ? 'Türkçe' : 'English';
}
