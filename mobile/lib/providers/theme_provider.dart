import 'package:flutter/material.dart';
import '../repositories/settings_repository.dart';

class ThemeProvider extends ChangeNotifier {
  final SettingsRepository _repo = SettingsRepository();

  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  Future<void> load() async {
    final settings = await _repo.loadLocal();
    _themeMode = settings.themeMode;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final settings = await _repo.loadLocal();
    await _repo.saveLocal(settings.copyWith(themeMode: mode));
  }
}
