import 'dart:io';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/detection_model.dart';

/// Local push notifications shown when a new detection arrives (works even
/// if the app has no server-side FCM configured, since polling happens in
/// the foreground/background isolate already).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  void Function(String? payload)? onNotificationTap;

  Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (response) => onNotificationTap?.call(response.payload),
    );

    if (Platform.isAndroid) {
      await Permission.notification.request();
      const channel = AndroidNotificationChannel(
        'monkey_detection_channel',
        'Monkey Detection Alerts',
        description: 'Alerts when a monkey is detected in your farm',
        importance: Importance.max,
        playSound: true,
      );
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }

  Future<void> showDetectionAlert(DetectionModel detection) async {
    final androidDetails = AndroidNotificationDetails(
      'monkey_detection_channel',
      'Monkey Detection Alerts',
      channelDescription: 'Alerts when a monkey is detected in your farm',
      importance: Importance.max,
      priority: Priority.high,
      styleInformation: detection.localImagePath != null
          ? BigPictureStyleInformation(
              FilePathAndroidBitmap(detection.localImagePath!),
              largeIcon: FilePathAndroidBitmap(detection.localImagePath!),
              contentTitle: 'Monkey Detected!',
              summaryText: '${detection.confidencePercent}% confidence',
            )
          : null,
      color: const Color(0xFFD32F2F),
    );
    final details = NotificationDetails(android: androidDetails, iOS: const DarwinNotificationDetails());

    await _plugin.show(
      detection.id.hashCode,
      'Monkey Detected!',
      '${detection.confidencePercent}% confidence at ${detection.detectionTime} on ${detection.farmName ?? "your farm"}',
      details,
      payload: detection.id,
    );
  }
}
