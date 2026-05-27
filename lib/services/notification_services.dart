import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:todo/models/task.dart';
import 'package:todo/ui/screens/notification_screen.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class NotifyHelper {
  static final NotifyHelper _instance = NotifyHelper._internal();
  factory NotifyHelper() => _instance;
  NotifyHelper._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initializeNotification() async {
    await _configureLocalTimezone();
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestSoundPermission: true,
          requestBadgePermission: true,
          requestAlertPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );
    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
    );
    await requestAndroidPermissions();
    requestIOSPermissions();
  }

  Future<void> requestAndroidPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        flutterLocalNotificationsPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();

    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();
  }

  Future<String?> getNotificationLaunchPayload() async {
    final details = await flutterLocalNotificationsPlugin
        .getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details?.notificationResponse?.payload;
    }
    return null;
  }

  void onDidReceiveNotificationResponse(
    NotificationResponse notificationResponse,
  ) async {
    final String? payload = notificationResponse.payload;
    if (payload == null || payload.isEmpty) return;
    debugPrint('notification payload: $payload');
    await Get.to(() => NotificationScreen(payload: payload));
  }

  Future<void> displayNotification({
    required String title,
    required String body,
  }) async {
    const androidPlatformChannelSpecifics = AndroidNotificationDetails(
      'todo_channel_id_1',
      'Todo Notifications',
      channelDescription: 'Notifications for your tasks',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );
    const iOSPlatformChannelSpecifics = DarwinNotificationDetails();
    const platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin.show(
      0,
      title,
      body,
      platformChannelSpecifics,
      payload: 'Default_Sound',
    );
  }

  /// Returns true when a reminder was scheduled, false when skipped or failed.
  Future<bool> scheduleTaskReminder(Task task) async {
    if (task.id == null) return false;

    final scheduledDate = _effectiveReminderTime(task);
    if (scheduledDate == null) {
      debugPrint(
        'Could not schedule reminder for task ${task.id}: invalid or past time',
      );
      return false;
    }

    final matchComponents = _matchDateTimeComponents(task.repeat);
    final scheduleMode = await _androidScheduleMode();

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        task.id!,
        task.title,
        'Reminder: ${task.note ?? ''}',
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'todo_channel_id_1',
            'Todo Notifications',
            channelDescription: 'Notifications for your tasks',
            importance: Importance.max,
            priority: Priority.high,
            playSound: true,
          ),
        ),
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
        payload: _taskPayload(task),
      );
      debugPrint(
        'Scheduled reminder for task ${task.id} at $scheduledDate (mode: $scheduleMode)',
      );
      return true;
    } catch (e) {
      debugPrint('Error scheduling notification for task ${task.id}: $e');
      return false;
    }
  }

  Future<AndroidScheduleMode> _androidScheduleMode() async {
    final android = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final canExact = await android?.canScheduleExactNotifications() ?? true;
    if (!canExact) {
      debugPrint('Exact alarms not allowed — using inexact schedule mode');
    }
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> cancelTaskReminder(int taskId) async {
    await flutterLocalNotificationsPlugin.cancel(taskId);
  }

  Future<void> rescheduleAllReminders(List<Task> tasks) async {
    for (final task in tasks) {
      if (task.isCompleted == 1) {
        await cancelTaskReminder(task.id!);
        continue;
      }
      await scheduleTaskReminder(task);
    }
  }

  String _taskPayload(Task task) {
    return '${task.title}|${task.note}|${task.date}|${task.startTime}';
  }

  DateTimeComponents? _matchDateTimeComponents(String? repeat) {
    switch (repeat) {
      case 'Daily':
        return DateTimeComponents.time;
      case 'Weekly':
        return DateTimeComponents.dayOfWeekAndTime;
      case 'Monthly':
        return DateTimeComponents.dayOfMonthAndTime;
      default:
        return null;
    }
  }

  /// Reminder = start time minus [remind] minutes. If that moment already passed
  /// but the task start is still in the future, schedule 1 minute before start.
  tz.TZDateTime? _effectiveReminderTime(Task task) {
    final start = _startDateTime(task);
    if (start == null || task.remind == null) return null;

    final startTz = _toLocalTz(start);
    final now = tz.TZDateTime.now(tz.local);

    if (task.repeat == 'None' && !startTz.isAfter(now)) {
      return null;
    }

    var reminder = startTz.subtract(Duration(minutes: task.remind!));

    if (reminder.isAfter(now)) {
      return reminder;
    }

    // Start is still in the future but "start - remind" is already past
    // (happens when start time is left at the current time).
    final oneMinuteBeforeStart = startTz.subtract(const Duration(minutes: 1));
    if (oneMinuteBeforeStart.isAfter(now)) {
      debugPrint(
        'Adjusted reminder for task ${task.id}: remind offset already passed, using 1 min before start',
      );
      return oneMinuteBeforeStart;
    }

    if (task.repeat != 'None') {
      return reminder;
    }

    return null;
  }

  DateTime? _startDateTime(Task task) {
    if (task.date == null || task.startTime == null) return null;
    try {
      final taskDate = DateFormat.yMd().parse(task.date!);
      final startTime = DateFormat('hh:mm a').parse(task.startTime!);
      return DateTime(
        taskDate.year,
        taskDate.month,
        taskDate.day,
        startTime.hour,
        startTime.minute,
      );
    } catch (e) {
      debugPrint('Error parsing start time: $e');
      return null;
    }
  }

  tz.TZDateTime _toLocalTz(DateTime dateTime) {
    return tz.TZDateTime(
      tz.local,
      dateTime.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
    );
  }

  Future<void> _configureLocalTimezone() async {
    tz.initializeTimeZones();
    try {
      final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));
      debugPrint('Timezone set to ${timeZoneInfo.identifier}');
    } catch (e) {
      debugPrint('Timezone error: $e. Using device offset fallback.');
      final offset = DateTime.now().timeZoneOffset;
      final hours = offset.inHours;
      // Etc/GMT signs are inverted: UTC+3 → Etc/GMT-3
      final locationName = 'Etc/GMT${hours >= 0 ? '-' : '+'}${hours.abs()}';
      try {
        tz.setLocalLocation(tz.getLocation(locationName));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }
  }

  void requestIOSPermissions() {
    flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }
}
