import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import 'api.dart';
import 'firebase_options.dart';

const _channel = AndroidNotificationChannel('orders', 'الأوردرات',
    description: 'إشعارات الأوردرات الجديدة', importance: Importance.high);
final _local = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage m) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// إشعارات الأوردرات: FCM + تسجيل التوكن عند عامل abab-push.
class Push {
  static bool _started = false;

  static Future<void> init() async {
    if (_started) {
      try {
        final t0 = await FirebaseMessaging.instance.getToken();
        if (t0 != null) register(t0);
      } catch (_) {}
      return;
    }
    try {
      await _initInner();
      _started = true;
    } catch (_) {}
  }

  static Future<void> _initInner() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    FirebaseMessaging.onBackgroundMessage(_bgHandler);
    await _local.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    await _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
    final m = FirebaseMessaging.instance;
    await m.requestPermission();
    FirebaseMessaging.onMessage.listen((msg) {
      final n = msg.notification;
      if (n != null) {
        _local.show(
            n.hashCode,
            n.title,
            n.body,
            NotificationDetails(
                android: AndroidNotificationDetails(_channel.id, _channel.name,
                    channelDescription: _channel.description,
                    importance: Importance.high,
                    priority: Priority.high)));
      }
    });
    m.onTokenRefresh.listen(register);
    final t = await m.getToken();
    if (t != null) register(t);
  }

  static Future<void> register(String fcmToken) async {
    if (Api.token == null) return;
    try {
      await http
          .post(Uri.parse('https://abab-push.mkareemhassan.workers.dev/register'),
              headers: {'Content-Type': 'text/plain;charset=utf-8'},
              body: jsonEncode({'session': Api.token, 'fcm': fcmToken}))
          .timeout(const Duration(seconds: 15));
    } catch (_) {}
  }

  static Future<void> unregister() async {
    try {
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) {
        await http
            .post(Uri.parse('https://abab-push.mkareemhassan.workers.dev/unregister'),
                headers: {'Content-Type': 'text/plain;charset=utf-8'},
                body: jsonEncode({'fcm': t}))
            .timeout(const Duration(seconds: 15));
      }
    } catch (_) {}
  }
}
