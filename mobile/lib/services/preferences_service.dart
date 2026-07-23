import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/storage_keys.dart';
import '../constants/app_constants.dart';
import '../models/settings_model.dart';
import '../models/user_model.dart';

/// Thin, typed wrapper around SharedPreferences for all non-sensitive
/// app state: settings, theme, locale, cached user profile, and the
/// last-seen detection id used by the polling service to detect changes.
class PreferencesService {
  PreferencesService._();
  static final PreferencesService instance = PreferencesService._();

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _sp async => _prefs ??= await SharedPreferences.getInstance();

  Future<SettingsModel> loadSettings() async {
    final sp = await _sp;
    return SettingsModel(
      serverBaseUrl: sp.getString(StorageKeys.baseUrl) ?? 'http://192.168.1.100:5000',
      confidenceThreshold: sp.getDouble(StorageKeys.confidenceThreshold) ?? AppConstants.defaultConfidenceThreshold,
      refreshIntervalSec: sp.getInt(StorageKeys.refreshIntervalSec) ?? 2,
      themeMode: _themeModeFromString(sp.getString(StorageKeys.themeMode)),
      alarmVolume: sp.getInt(StorageKeys.alarmVolume) ?? 80,
      mobileAlarmEnabled: sp.getBool(StorageKeys.mobileAlarmEnabled) ?? true,
      vibrationEnabled: sp.getBool(StorageKeys.vibrationEnabled) ?? true,
      imageDownloadEnabled: sp.getBool(StorageKeys.imageDownloadEnabled) ?? true,
      notificationsEnabled: sp.getBool(StorageKeys.notificationsEnabled) ?? true,
      localeCode: sp.getString(StorageKeys.localeCode) ?? 'en',
    );
  }

  Future<void> saveSettings(SettingsModel settings) async {
    final sp = await _sp;
    await sp.setString(StorageKeys.baseUrl, settings.serverBaseUrl);
    await sp.setDouble(StorageKeys.confidenceThreshold, settings.confidenceThreshold);
    await sp.setInt(StorageKeys.refreshIntervalSec, settings.refreshIntervalSec);
    await sp.setString(StorageKeys.themeMode, settings.themeMode.name);
    await sp.setInt(StorageKeys.alarmVolume, settings.alarmVolume);
    await sp.setBool(StorageKeys.mobileAlarmEnabled, settings.mobileAlarmEnabled);
    await sp.setBool(StorageKeys.vibrationEnabled, settings.vibrationEnabled);
    await sp.setBool(StorageKeys.imageDownloadEnabled, settings.imageDownloadEnabled);
    await sp.setBool(StorageKeys.notificationsEnabled, settings.notificationsEnabled);
    await sp.setString(StorageKeys.localeCode, settings.localeCode);
  }

  ThemeMode _themeModeFromString(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveCurrentUser(UserModel user) async {
    final sp = await _sp;
    await sp.setString(StorageKeys.currentUser, jsonEncode(user.toJson()));
  }

  Future<UserModel?> loadCurrentUser() async {
    final sp = await _sp;
    final raw = sp.getString(StorageKeys.currentUser);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearCurrentUser() async {
    final sp = await _sp;
    await sp.remove(StorageKeys.currentUser);
  }

  /// The last detection `id` the app has already processed. The polling
  /// service compares the server's latest id against this value; a mismatch
  /// is the ONLY trigger for downloading a new image / updating the
  /// dashboard / appending history — this is what prevents duplicate
  /// history rows and stale-image bugs.
  Future<String?> getLastSeenDetectionId() async {
    final sp = await _sp;
    return sp.getString(StorageKeys.lastSeenDetectionId);
  }

  Future<void> setLastSeenDetectionId(String id) async {
    final sp = await _sp;
    await sp.setString(StorageKeys.lastSeenDetectionId, id);
  }
}
