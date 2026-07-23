import 'package:flutter/material.dart';
import '../models/settings_model.dart';
import '../repositories/settings_repository.dart';
import '../services/api_service.dart';

enum ViewState { idle, loading, error }

class SettingsProvider extends ChangeNotifier {
  final SettingsRepository _repo = SettingsRepository();

  SettingsModel _settings = SettingsModel.defaults();
  SettingsModel get settings => _settings;

  ViewState state = ViewState.idle;
  String? errorMessage;

  Future<void> load() async {
    _settings = await _repo.loadLocal();
    ApiService.instance.setBaseUrl(_settings.serverBaseUrl);
    notifyListeners();
  }

  Future<void> update(SettingsModel Function(SettingsModel current) updater) async {
    _settings = updater(_settings);
    ApiService.instance.setBaseUrl(_settings.serverBaseUrl);
    notifyListeners();
    await _repo.saveLocal(_settings);
  }

  Future<void> updateServerUrl(String url) => update((s) => s.copyWith(serverBaseUrl: url));

  Future<void> updateConfidenceThreshold(double value) => update((s) => s.copyWith(confidenceThreshold: value));

  Future<void> updateRefreshInterval(int seconds) => update((s) => s.copyWith(refreshIntervalSec: seconds));

  Future<void> updateAlarmVolume(int volume) => update((s) => s.copyWith(alarmVolume: volume));

  Future<void> toggleMobileAlarm(bool enabled) => update((s) => s.copyWith(mobileAlarmEnabled: enabled));

  Future<void> toggleVibration(bool enabled) => update((s) => s.copyWith(vibrationEnabled: enabled));

  Future<void> toggleImageDownload(bool enabled) => update((s) => s.copyWith(imageDownloadEnabled: enabled));

  Future<void> toggleNotifications(bool enabled) => update((s) => s.copyWith(notificationsEnabled: enabled));

  Future<void> applyServerDefaults() async {
    try {
      final defaults = await _repo.fetchServerDefaults();
      await update((s) => s.copyWith(
            confidenceThreshold: double.tryParse('${defaults['default_confidence_threshold']}') ?? s.confidenceThreshold,
          ));
    } catch (_) {
      // Non-fatal: keep local defaults if the server is unreachable.
    }
  }
}
