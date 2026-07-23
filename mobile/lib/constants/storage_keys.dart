/// Keys used with SharedPreferences / FlutterSecureStorage.
class StorageKeys {
  StorageKeys._();

  // Secure storage (sensitive)
  static const String accessToken = 'secure_access_token';
  static const String refreshToken = 'secure_refresh_token';

  // Shared preferences (non-sensitive)
  static const String currentUser = 'current_user_json';
  static const String baseUrl = 'server_base_url';
  static const String themeMode = 'theme_mode';
  static const String localeCode = 'locale_code';
  static const String confidenceThreshold = 'confidence_threshold';
  static const String refreshIntervalSec = 'refresh_interval_sec';
  static const String alarmVolume = 'alarm_volume';
  static const String mobileAlarmEnabled = 'mobile_alarm_enabled';
  static const String vibrationEnabled = 'vibration_enabled';
  static const String imageDownloadEnabled = 'image_download_enabled';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String lastSeenDetectionId = 'last_seen_detection_id';
}
