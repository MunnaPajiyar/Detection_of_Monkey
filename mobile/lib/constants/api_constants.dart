/// Base URLs and endpoint paths for the Flask REST API.
///
/// The base URL is user-configurable at runtime from Settings (Raspberry Pi /
/// server IP), so [ApiConstants.baseUrl] is only the factory default used
/// before the user has configured anything.
class ApiConstants {
  ApiConstants._();

  static const String defaultBaseUrl = 'http://192.168.1.100:5000';
  static const String apiPrefix = '/api/v1';

  static const String login = '$apiPrefix/auth/login';
  static const String register = '$apiPrefix/auth/register';
  static const String refresh = '$apiPrefix/auth/refresh';
  static const String me = '$apiPrefix/auth/me';
  static const String changePassword = '$apiPrefix/auth/change-password';
  static const String forgotPassword = '$apiPrefix/auth/forgot-password';
  static const String resetPassword = '$apiPrefix/auth/reset-password';

  static const String farmers = '$apiPrefix/farmers';
  static const String myFarmerProfile = '$apiPrefix/farmers/me';

  static const String devices = '$apiPrefix/devices';

  static const String detectionsLatest = '$apiPrefix/detections/latest';
  static const String detections = '$apiPrefix/detections';

  static const String analyticsSummary = '$apiPrefix/analytics/summary';
  static const String analyticsTrends = '$apiPrefix/analytics/trends';
  static const String analyticsPeakHours = '$apiPrefix/analytics/peak-hours';
  static const String analyticsAlarmBreakdown = '$apiPrefix/analytics/alarm-breakdown';

  static const String settingsPublic = '$apiPrefix/settings/public';
  static const String settings = '$apiPrefix/settings';

  static const String reportsPdf = '$apiPrefix/reports/pdf';
  static const String reportsCsv = '$apiPrefix/reports/csv';
  static const String reportsExcel = '$apiPrefix/reports/excel';

  static const String notifications = '$apiPrefix/notifications';
  static const String deviceToken = '$apiPrefix/notifications/device-token';

  static const String health = '$apiPrefix/health';
}
