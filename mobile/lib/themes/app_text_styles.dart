import 'package:flutter/material.dart';

class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'Roboto';

  static const TextStyle displayLarge = TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: -0.5);
  static const TextStyle headline = TextStyle(fontSize: 22, fontWeight: FontWeight.w700);
  static const TextStyle title = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
  static const TextStyle subtitle = TextStyle(fontSize: 15, fontWeight: FontWeight.w500);
  static const TextStyle body = TextStyle(fontSize: 14, fontWeight: FontWeight.normal);
  static const TextStyle caption = TextStyle(fontSize: 12, fontWeight: FontWeight.normal);
  static const TextStyle button = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.3);
}
