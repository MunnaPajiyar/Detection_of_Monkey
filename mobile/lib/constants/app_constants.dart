class AppConstants {
  AppConstants._();

  static const String appName = 'Monkey Guard AI';
  static const String appTagline = 'Smart Agriculture Protection System';
  static const String developerInfo = 'BEIT Final Year Major Project';

  static const Duration splashDuration = Duration(seconds: 3);
  static const Duration defaultPollingInterval = Duration(seconds: 2);
  static const Duration deviceOnlineWindow = Duration(seconds: 30);

  static const double defaultConfidenceThreshold = 0.80;
  static const int defaultAlarmTimeoutSec = 3;

  static const List<String> supportedLanguageCodes = ['en', 'ne', 'mai'];

  static const Map<String, String> languageNames = {
    'en': 'English',
    'ne': 'नेपाली (Nepali)',
    'mai': 'मैथिली (Maithili)',
  };
}

enum UserRole { superAdmin, admin, farmer }

extension UserRoleX on UserRole {
  static UserRole fromString(String? value) {
    switch (value) {
      case 'super_admin':
        return UserRole.superAdmin;
      case 'admin':
        return UserRole.admin;
      case 'farmer':
      default:
        return UserRole.farmer;
    }
  }

  String get apiValue {
    switch (this) {
      case UserRole.superAdmin:
        return 'super_admin';
      case UserRole.admin:
        return 'admin';
      case UserRole.farmer:
        return 'farmer';
    }
  }
}

enum AlarmSource { raspberryPiSpeaker, bluetoothSpeaker, mobileAlarm, both }

extension AlarmSourceX on AlarmSource {
  static AlarmSource fromString(String? value) {
    switch (value) {
      case 'bluetooth_speaker':
        return AlarmSource.bluetoothSpeaker;
      case 'mobile_alarm':
        return AlarmSource.mobileAlarm;
      case 'both':
        return AlarmSource.both;
      case 'raspberry_pi_speaker':
      default:
        return AlarmSource.raspberryPiSpeaker;
    }
  }

  String get apiValue {
    switch (this) {
      case AlarmSource.raspberryPiSpeaker:
        return 'raspberry_pi_speaker';
      case AlarmSource.bluetoothSpeaker:
        return 'bluetooth_speaker';
      case AlarmSource.mobileAlarm:
        return 'mobile_alarm';
      case AlarmSource.both:
        return 'both';
    }
  }
}
