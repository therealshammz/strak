import 'dart:async';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter/material.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static AndroidScheduleMode? _resolvedScheduleMode;

  static Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    _initialized = true;
    await _createNotificationChannels();
  }

  static Future<void> _createNotificationChannels() async {
    const channels = [
      AndroidNotificationChannel(
        'pomodoro_channel',
        'Pomodoro Timer',
        description: 'Timer notifications',
        importance: Importance.high,
        playSound: true,
      ),
      AndroidNotificationChannel(
        'reminder_channel',
        'Activity Reminders',
        description: 'Activity reminders',
        importance: Importance.high,
        playSound: true,
      ),
      AndroidNotificationChannel(
        'daily_summary_channel',
        'Daily Summary',
        description: 'Daily summary notifications',
        importance: Importance.defaultImportance,
      ),
    ];

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      for (final channel in channels) {
        await androidPlugin.createNotificationChannel(channel);
      }
    }
  }

  static void _onNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      debugPrint('Notification tapped: $payload');
    }
  }

  static Future<bool> requestPermission() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final granted = await androidPlugin.requestNotificationsPermission();
      // On Android < 13 there is no runtime notification permission, so the
      // plugin returns null and notifications are allowed by default.
      return granted ?? true;
    }
    return true;
  }

  static Future<void> schedulePomodoroComplete(String activityTitle) async {
    await _plugin.show(
      0,
      'Pomodoro Complete!',
      'Time to take a break. Great work on "$activityTitle"',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'pomodoro_channel',
          'Pomodoro Timer',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
      ),
    );
  }

  static Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    final cached = _resolvedScheduleMode;
    if (cached != null) return cached;

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) {
      return _resolvedScheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    }

    var canScheduleExact = await androidPlugin.canScheduleExactNotifications();
    if (canScheduleExact != true) {
      try {
        final sdkInt = _androidSdkInt();
        bool? requested;
        if (sdkInt != null && sdkInt >= 31 && sdkInt <= 33) {
          // On Android 12/13 the request may hand off to system settings and
          // only settle when the user returns. If it does not settle
          // synchronously, fall back to inexact scheduling and do not
          // re-prompt for the rest of this app session.
          requested = await androidPlugin
              .requestExactAlarmsPermission()
              .timeout(const Duration(seconds: 2), onTimeout: () => null);
          if (requested == null) {
            return _resolvedScheduleMode =
                AndroidScheduleMode.inexactAllowWhileIdle;
          }
        } else {
          requested = await androidPlugin.requestExactAlarmsPermission();
        }
        canScheduleExact = requested;
      } catch (e) {
        // Throws on Android 12/13 when the permission was revoked and the
        // system settings can no longer re-grant it.
        debugPrint('requestExactAlarmsPermission failed: $e');
        canScheduleExact = false;
      }
      if (canScheduleExact != true) {
        canScheduleExact = await androidPlugin.canScheduleExactNotifications();
      }
    }

    return _resolvedScheduleMode = canScheduleExact == true
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  static int? _androidSdkInt() {
    if (!Platform.isAndroid) return null;
    final match = RegExp(r'\(API (\d+)\)')
        .firstMatch(Platform.operatingSystemVersion);
    return match == null ? null : int.tryParse(match.group(1)!);
  }

  static Future<void> scheduleActivityReminder({
    required int id,
    required String title,
    required DateTime scheduledTime,
  }) async {
    if (scheduledTime.isBefore(DateTime.now())) {
      debugPrint('Skipping reminder "$title": trigger time is in the past');
      return;
    }
    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);
    await _plugin.zonedSchedule(
      id,
      'Activity Reminder',
      'Upcoming: $title',
      tzTime,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel',
          'Activity Reminders',
          importance: Importance.high,
          priority: Priority.high,
          visibility: NotificationVisibility.private,
        ),
      ),
      androidScheduleMode: await _resolveAndroidScheduleMode(),
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> scheduleDailySummary(int hour, int minute) async {
    await _plugin.zonedSchedule(
      9999,
      'Daily Summary',
      'Tap to review your day',
      _nextInstanceOfTime(hour, minute),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_summary_channel',
          'Daily Summary',
          importance: Importance.defaultImportance,
          visibility: NotificationVisibility.private,
        ),
      ),
      androidScheduleMode: await _resolveAndroidScheduleMode(),
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  static Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id);
  }

  /// Derives a stable, non-negative Android notification id from an
  /// activity id (UUID string).
  static int activityReminderId(String activityId) {
    var hash = 0;
    for (final unit in activityId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return hash;
  }

  /// Keeps the scheduled reminder for [activityId] in sync with the
  /// activity's current reminder settings.
  static Future<void> syncActivityReminder({
    required String activityId,
    required String title,
    required bool hasReminder,
    required DateTime? plannedStartTime,
    required int reminderMinutesBefore,
  }) async {
    final id = activityReminderId(activityId);
    if (hasReminder && plannedStartTime != null) {
      await scheduleActivityReminder(
        id: id,
        title: title,
        scheduledTime: plannedStartTime
            .subtract(Duration(minutes: reminderMinutesBefore)),
      );
    } else {
      await cancelReminder(id);
    }
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
