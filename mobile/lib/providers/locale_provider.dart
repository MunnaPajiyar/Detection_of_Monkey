import 'package:flutter/material.dart';
import '../repositories/settings_repository.dart';

/// Drives app-wide localization (English / Nepali / Maithili, extensible to
/// more Nepalese languages by adding an ARB file + locale code here).
class LocaleProvider extends ChangeNotifier {
  final SettingsRepository _repo = SettingsRepository();

  Locale _locale = const Locale('en');
  Locale get locale => _locale;

  Future<void> load() async {
    final settings = await _repo.loadLocal();
    _locale = Locale(settings.localeCode);
    notifyListeners();
  }

  Future<void> setLocale(String languageCode) async {
    _locale = Locale(languageCode);
    notifyListeners();
    final settings = await _repo.loadLocal();
    await _repo.saveLocal(settings.copyWith(localeCode: languageCode));
  }
}
