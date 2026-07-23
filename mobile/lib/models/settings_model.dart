import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// All user-configurable app settings (Settings screen), persisted locally.
class SettingsModel {
  final String serverBaseUrl;
  final double confidenceThreshold;
  final int refreshIntervalSec;
  final ThemeMode themeMode;
  final int alarmVolume;
  final bool mobileAlarmEnabled;
  final bool vibrationEnabled;
  final bool imageDownloadEnabled;
  final bool notificationsEnabled;
  final String localeCode;

  const SettingsModel({
    required this.serverBaseUrl,
    required this.confidenceThreshold,
    required this.refreshIntervalSec,
    required this.themeMode,
    required this.alarmVolume,
    required this.mobileAlarmEnabled,
    required this.vibrationEnabled,
    required this.imageDownloadEnabled,
    required this.notificationsEnabled,
    required this.localeCode,
  });

  factory SettingsModel.defaults() => const SettingsModel(
        serverBaseUrl: 'http://192.168.1.100:5000',
        confidenceThreshold: AppConstants.defaultConfidenceThreshold,
        refreshIntervalSec: 2,
        themeMode: ThemeMode.system,
        alarmVolume: 80,
        mobileAlarmEnabled: true,
        vibrationEnabled: true,
        imageDownloadEnabled: true,
        notificationsEnabled: true,
        localeCode: 'en',
      );

  SettingsModel copyWith({
    String? serverBaseUrl,
    double? confidenceThreshold,
    int? refreshIntervalSec,
    ThemeMode? themeMode,
    int? alarmVolume,
    bool? mobileAlarmEnabled,
    bool? vibrationEnabled,
    bool? imageDownloadEnabled,
    bool? notificationsEnabled,
    String? localeCode,
  }) {
    return SettingsModel(
      serverBaseUrl: serverBaseUrl ?? this.serverBaseUrl,
      confidenceThreshold: confidenceThreshold ?? this.confidenceThreshold,
      refreshIntervalSec: refreshIntervalSec ?? this.refreshIntervalSec,
      themeMode: themeMode ?? this.themeMode,
      alarmVolume: alarmVolume ?? this.alarmVolume,
      mobileAlarmEnabled: mobileAlarmEnabled ?? this.mobileAlarmEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      imageDownloadEnabled: imageDownloadEnabled ?? this.imageDownloadEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      localeCode: localeCode ?? this.localeCode,
    );
  }
}
