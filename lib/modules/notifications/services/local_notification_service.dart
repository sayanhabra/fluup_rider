import 'dart:convert';
import 'dart:ui';
import 'package:adm_rider/modules/notifications/services/fcm_service.dart';
import 'package:adm_rider/modules/notifications/services/notification_navigation_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'fluup_notifications',
    'Fluup Notifications',
    description: 'Notifications from Fluup',
    importance: Importance.high,
  );

  Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings(
      '@drawable/ic_stat_fluup',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      onDidReceiveNotificationResponse: _onNotificationTap,
      settings: settings,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  Future<bool?> requestPermission() async {
    final androidImplementation = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImplementation != null) {
      return await androidImplementation.requestNotificationsPermission();
    }
    return null;
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'fluup_notifications',
      'Fluup Notifications',
      channelDescription: 'Notifications from Fluup',
      icon: '@drawable/ic_stat_fluup',
      color: Color(0xFFE52535),
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;

    if (payload == null || payload.isEmpty) {
      return;
    }

    debugPrint('Local notification tapped: $payload');
    try {
      final decoded = jsonDecode(payload);
      debugPrint('Decoded: $decoded');
      final Map<String, dynamic> data = decoded is Map<String, dynamic>
          ? decoded
          : Map<String, dynamic>.from(decoded as Map);

      final event = data['event']?.toString().toUpperCase();
      final type = data['type']?.toString().toUpperCase();
      if (event == 'RIDER_OFFER' || type == 'RIDER_OFFER') {
        FcmService.instance.handleNotificationPayload(data);
      }
      NotificationNavigationHandler.handleDataTap(data);
    } catch (e) {
      debugPrint('Failed to parse local notification payload: $e');
    }
  }
}
