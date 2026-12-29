import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class LoanNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static const NotificationDetails reminderDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'loan_reminders',
      'Loan Reminders',
      channelDescription: 'Notifications about your loans.',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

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

  static tz.TZDateTime reminderTime(DateTime dueDateTime, {bool demo = false}) {
    final DateTime notificationTime;

    if (demo) {
      notificationTime = DateTime.now().add(const Duration(seconds: 30));
    } else {
      notificationTime = dueDateTime.subtract(const Duration(hours: 1));
    }

    return tz.TZDateTime.from(notificationTime, tz.UTC);
  }

  static Future<int?> pendingReminderId(String loanId) async {
    final pending = await _plugin.pendingNotificationRequests();

    for (PendingNotificationRequest notification in pending) {
      if (notification.payload == loanId) return notification.id;
    }

    return null;
  }

  static Future<int> nextReminderId() async {
    final pending = await _plugin.pendingNotificationRequests();
    final active = await _plugin.getActiveNotifications();

    final usedIds = <int>{};

    for (PendingNotificationRequest notification in pending) {
      usedIds.add(notification.id);
    }

    for (final ActiveNotification notification in active) {
      final id = notification.id;
      if (id != null) {
        usedIds.add(id);
      }
    }

    int candidate = 1;

    while (usedIds.contains(candidate)) {
      candidate++;
    }

    return candidate;
  }

  static Future<bool> scheduleReminder(
    Loan loan,
    String itemName, {
    bool demo = false,
  }) async {
    if (await pendingReminderId(loan.loanId) != null) return true;

    final granted = await requestNotificationPermission();
    if (!granted) return false;

    final alarmGranted = await requestExactAlarmPermission();
    if (!alarmGranted) return false;

    final id = await nextReminderId();
    final reminderDateTime = reminderTime(loan.dueDateTime, demo: demo);

    await _plugin.zonedSchedule(
      id: id,
      title: itemName,
      body: demo
          ? 'This is a test equipment return reminder.'
          : 'This item is due back in 1 hour.',
      scheduledDate: reminderDateTime,
      notificationDetails: reminderDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: loan.loanId,
    );

    return true;
  }

  static Future<void> cancelReminder(String loanId) async {
    final id = await pendingReminderId(loanId);

    if (id == null) return;

    await _plugin.cancel(id: id);
  }
}
