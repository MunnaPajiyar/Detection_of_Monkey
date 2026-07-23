// Basic smoke test: the app boots to the splash screen without throwing.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:monkey_detection_app/app.dart';
import 'package:monkey_detection_app/providers/auth_provider.dart';
import 'package:monkey_detection_app/providers/theme_provider.dart';
import 'package:monkey_detection_app/providers/locale_provider.dart';
import 'package:monkey_detection_app/providers/settings_provider.dart';
import 'package:monkey_detection_app/providers/detection_provider.dart';
import 'package:monkey_detection_app/providers/analytics_provider.dart';
import 'package:monkey_detection_app/providers/connectivity_provider.dart';
import 'package:monkey_detection_app/providers/admin_provider.dart';

void main() {
  testWidgets('App boots and shows the splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
          ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => DetectionProvider()),
          ChangeNotifierProvider(create: (_) => AnalyticsProvider()),
          ChangeNotifierProvider(create: (_) => AdminProvider()),
        ],
        child: const MonkeyGuardApp(),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });
}
