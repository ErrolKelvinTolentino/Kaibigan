import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/reminders/reminder_planner.dart';
import '../../features/reminders/reminders_controller.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static Future<void>? _timeZoneReady;

  static const AndroidNotificationDetails _androidDetails =
      AndroidNotificationDetails(
    'kaibigan_reminders',
    'Gentle reminders',
    channelDescription:
        'Reminders you turned on for check-ins and routines. Never more than you chose.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  static const NotificationDetails _details = NotificationDetails(
    android: _androidDetails,
    iOS: DarwinNotificationDetails(),
  );

  static Future<void> init() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Permission is asked later, at the moment someone turns a reminder on.
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _notificationsPlugin.initialize(settings);
    } catch (e) {
      debugPrint('Notification initialization error: $e');
    }
  }

  static bool get supportsScheduling =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> _ensureTimeZone() => _timeZoneReady ??= () async {
        tzdata.initializeTimeZones();
        try {
          final info = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(info.identifier));
        } catch (e) {
          // Fall back to any zone with today's offset (e.g. Asia/Manila for
          // +08:00) so a daily time still lands at the right wall-clock hour.
          final offset = DateTime.now().timeZoneOffset.inMilliseconds;
          final match = tz.timeZoneDatabase.locations.values.where(
            (location) => location.currentTimeZone.offset == offset,
          );
          if (match.isNotEmpty) tz.setLocalLocation(match.first);
          debugPrint('Local time zone lookup failed, using offset: $e');
        }
      }();

  static tz.TZDateTime nextInstanceOf(TimeOfDay time, [tz.TZDateTime? from]) {
    final now = from ?? tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
        now.location, now.year, now.month, now.day, time.hour, time.minute);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    return next;
  }

  static Future<void> replaceDailyReminders(
      List<PlannedReminder> reminders) async {
    if (!supportsScheduling) return;
    await _ensureTimeZone();
    await _notificationsPlugin.cancelAll();
    for (final reminder in reminders) {
      await _notificationsPlugin.zonedSchedule(
        reminder.id,
        reminder.title,
        reminder.body,
        nextInstanceOf(reminder.time),
        _details,
        // Inexact is kinder to the battery and needs no exact-alarm
        // permission; a gentle nudge a few minutes late is fine.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: reminder.payload,
      );
    }
  }

  static Future<bool> hasPermission() async {
    if (!supportsScheduling) return false;
    try {
      final android =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.areNotificationsEnabled() ?? false;
      }
      final ios = _notificationsPlugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final options = await ios?.checkPermissions();
      return options?.isEnabled ?? false;
    } catch (e) {
      debugPrint('Notification permission check error: $e');
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    if (!supportsScheduling) return false;
    try {
      final android =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _notificationsPlugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    } catch (e) {
      debugPrint('Notification permission error: $e');
      return false;
    }
  }
}

/// The real scheduler: daily local notifications on Android and iOS.
class LocalReminderScheduler implements ReminderScheduler {
  @override
  bool get isSupported => NotificationService.supportsScheduling;

  @override
  Future<bool> hasPermission() => NotificationService.hasPermission();

  @override
  Future<bool> requestPermission() => NotificationService.requestPermission();

  @override
  Future<void> replaceAll(List<PlannedReminder> reminders) =>
      NotificationService.replaceDailyReminders(reminders);
}
