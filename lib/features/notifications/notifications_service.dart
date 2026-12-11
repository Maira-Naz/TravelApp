import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _inited = false;

  static Future<void> init() async {
    if (_inited) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(const InitializationSettings(android: android, iOS: ios));
    _inited = true;
  }

  /// Sirf app khuli ho tab call karo (background me permission dialog nahi khul sakta).
  static Future<void> requestPermission() async {
    try {
      await init();
      await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    } catch (_) {}
  }

  static Future<void> cancelAll() async {
    try {
      await init();
      await _plugin.cancelAll();
    } catch (_) {}
  }

  static Future<void> show({required String title, required String body, required String id}) async {
    await init();
    await _plugin.show(
      id.hashCode, // har alert ka alag id taake purana overwrite na ho
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'trip_alerts',
          'Trip Alerts',
          channelDescription: 'Weather & disaster alerts for your trips',
          importance: Importance.max,
          priority: Priority.high,
          color: Color(0xFFC4472E),
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true),
      ),
    );
  }
}