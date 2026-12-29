import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LoanNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<bool> init() async {
    final androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    final settings = InitializationSettings(android: androidSettings);

    return await _plugin.initialize(settings: settings) ?? false;
  }

  static Future<bool> requestNotificationPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin == null) return false;

    if (await androidPlugin.areNotificationsEnabled() == true) return true;

    return await androidPlugin.requestNotificationsPermission() ?? false;
  }

  static Future<bool> requestExactAlarmPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin == null) return false;

    if (await androidPlugin.canScheduleExactNotifications() == true) {
      return true;
    }

    return await androidPlugin.requestExactAlarmsPermission() ?? false;
  }
}
