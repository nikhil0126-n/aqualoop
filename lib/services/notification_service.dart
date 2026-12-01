import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows AquaLoop events as real notifications in the Android status bar.
///
/// This is a *local* notification service; it does not need a backend server.
/// Call [init] once from main() and [show] whenever an event should be shown.
/// All calls are guarded so widget tests and unsupported platforms are safe.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String channelId = 'aqualoop_orders';
  static const String channelName = 'Order updates';
  static const String channelDescription =
      'Order placed, accepted and delivery status updates.';

  bool _initialized = false;
  int _nextId = 1;

  /// Initialises the plugin, creates the Android channel and asks for the
  /// POST_NOTIFICATIONS permission on Android 13+.
  Future<void> init() async {
    if (_initialized) return;
    try {
      if (kIsWeb || !Platform.isAndroid) return;

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: settings);

      final android = _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );
      await android?.requestNotificationsPermission();
      _initialized = true;
    } catch (error) {
      debugPrint('Local notifications unavailable: $error');
    }
  }

  /// Displays a notification in the phone's notification shade.
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.message,
        ticker: 'AquaLoop notification',
      );
      const details = NotificationDetails(android: androidDetails);
      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (error) {
      debugPrint('Could not show notification: $error');
    }
  }
}
