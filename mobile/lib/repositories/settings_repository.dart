import '../constants/api_constants.dart';
import '../models/settings_model.dart';
import '../services/api_service.dart';
import '../services/preferences_service.dart';

class SettingsRepository {
  final ApiService _api = ApiService.instance;
  final PreferencesService _prefs = PreferencesService.instance;

  Future<SettingsModel> loadLocal() => _prefs.loadSettings();

  Future<void> saveLocal(SettingsModel settings) => _prefs.saveSettings(settings);

  /// Server-side defaults (confidence threshold, alarm timeout, alarm source,
  /// supported languages) — used to pre-fill Settings on first login.
  Future<Map<String, dynamic>> fetchServerDefaults() async {
    return _api.get<Map<String, dynamic>>(ApiConstants.settingsPublic, (d) => d as Map<String, dynamic>);
  }
}
