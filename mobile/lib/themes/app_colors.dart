import 'package:flutter/material.dart';

/// Brand palette for the wildlife-monitoring / smart-agriculture look:
/// forest greens for "farm/safe", amber/red for "alert/alarm".
class AppColors {
  AppColors._();

  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color primaryGreenDark = Color(0xFF1B5E20);
  static const Color primaryGreenLight = Color(0xFF66BB6A);

  static const Color accentAmber = Color(0xFFFFA000);
  static const Color alertRed = Color(0xFFD32F2F);
  static const Color alertRedDark = Color(0xFFB71C1C);
  static const Color safeGreen = Color(0xFF43A047);

  static const Color infoBlue = Color(0xFF1976D2);

  static const Color lightBackground = Color(0xFFF4F7F4);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF10140F);
  static const Color darkSurface = Color(0xFF1B221A);

  static const Color textPrimaryLight = Color(0xFF1A1C19);
  static const Color textSecondaryLight = Color(0xFF49544A);
  static const Color textPrimaryDark = Color(0xFFE3E8E1);
  static const Color textSecondaryDark = Color(0xFFAAB4A8);

  static const List<Color> gradientGreen = [primaryGreenDark, primaryGreen, primaryGreenLight];
  static const List<Color> gradientAlert = [alertRedDark, alertRed];
}
