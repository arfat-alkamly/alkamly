import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Opt-in local notifications service for the store owner on Android.
/// Never sends automatic messages to customers.
class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static const String _prefOptInKey = 'alkamly_local_notifications_enabled';
  static const String _channelId = 'alkamly_reminders';
  static const String _channelName = 'تذكيرات تموينات الكاملي';
  static const String _channelDescription =
      'تنبيهات محلية لمواعيد المتابعة وتذكيرات الديون';

  static Future<void> initialize() async {
    if (_initialized || kIsWeb || !Platform.isAndroid) return;
    tz.initializeTimeZones();
    // Yemen timezone (UTC+3, Asia/Aden)
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Aden'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@drawable/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  static Future<bool> isOptedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefOptInKey) ?? false;
  }

  static Future<bool> setOptIn(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (!enabled) {
      await prefs.setBool(_prefOptInKey, false);
      await cancelAll();
      return true;
    }

    final granted = await requestPermission();
    await prefs.setBool(_prefOptInKey, granted);
    return granted;
  }

  static Future<bool> requestPermission() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    await initialize();
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return false;
    final granted = await androidPlugin.requestNotificationsPermission();
    return granted ?? false;
  }

  static Future<bool> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    if (!await isOptedIn()) return false;
    await initialize();

    if (scheduledAt.isBefore(DateTime.now())) {
      return false;
    }

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledAt, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return true;
  }

  static Future<void> cancelReminder(int id) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await initialize();
    await _plugin.cancel(id);
  }

  static Future<void> cancelAll() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await initialize();
    await _plugin.cancelAll();
  }
}
