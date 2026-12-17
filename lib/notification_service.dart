import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();

    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _plugin.initialize(settings: settings);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();

    _initialized = true;
  }

  static tz.TZDateTime _nextOccurrence(
    int weekday,
    int hour,
    int minute,
  ) {
    final now = tz.TZDateTime.now(tz.local);

    var daysUntil = (weekday - now.weekday + 7) % 7;

    var result = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    ).add(Duration(days: daysUntil));

    if (!result.isAfter(now)) {
      result = result.add(const Duration(days: 7));
    }

    return result;
  }

  static NotificationDetails _details(bool vibration) {
    
  
    return NotificationDetails(
      
android: AndroidNotificationDetails(
  'ders_programi_bildirimleri',
  'Ders Programı Bildirimleri',
  channelDescription: 'Ders ve teneffüs hatırlatmaları',
  
  importance: Importance.max,
  priority: Priority.high,
  
  timeoutAfter: 5 * 60 * 1000,
  enableVibration: vibration,
  vibrationPattern: vibration
      ? Int64List.fromList([0, 500, 200, 500])
      : null,
),

    );
  }
  static Future<void> showHyIconTestNotification() async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'hy_icon_test',
      'HY Simge Testi',
      channelDescription: 'HY bildirim simgesi denemesi',
      icon: 'ic_hy_book_notification',
      importance: Importance.max,
      priority: Priority.high,
      
      timeoutAfter: 5 * 60 * 1000,
      enableVibration: false,
    );

    await _plugin.show(
      id: 99999,
      title: 'HY simge testi',
      body: 'Kitap simgesi doğru görüntüleniyor.',
      notificationDetails: const NotificationDetails(
        android: androidDetails,
      ),
    );
  }


  static Future<void> scheduleNotifications({
    required List<Map<String, dynamic>> schedule,
    required List<String> periods,
    required List<String> days,
    required bool enabled,
    required bool vibration,
  }) async {
    await initialize();

    // Önce eski ders ve teneffüs bildirimlerini temizle.
    for (int id = 1; id <= 500; id++) {
      await _plugin.cancel(id: id);
    }

    for (int id = 1001; id <= 1500; id++) {
      await _plugin.cancel(id: id);
    }

    if (!enabled) return;

    for (int dayIndex = 0; dayIndex < days.length; dayIndex++) {
      final dayLessons = schedule
          .where((entry) => entry['day'] == days[dayIndex])
          .toList();

      dayLessons.sort(
        (a, b) => (a['period'] as int).compareTo(b['period'] as int),
      );

      if (dayLessons.isEmpty) continue;

      for (int i = 0; i < dayLessons.length; i++) {
        final entry = dayLessons[i];
        final period = entry['period'] as int;

        if (period < 1 || period > periods.length) continue;

        final times = periods[period - 1].split(' - ');
        if (times.length != 2) continue;

        final startParts = times[0].split(':');
        final endParts = times[1].split(':');

        if (startParts.length != 2 || endParts.length != 2) {
          continue;
        }

        final startHour = int.tryParse(startParts[0]);
        final startMinute = int.tryParse(startParts[1]);
        final endHour = int.tryParse(endParts[0]);
        final endMinute = int.tryParse(endParts[1]);

        if (startHour == null ||
            startMinute == null ||
            endHour == null ||
            endMinute == null) {
          continue;
        }

        // Ders başlamadan 1 dakika önce.
        final lessonReminder = _nextOccurrence(
          dayIndex + 1,
          startHour,
          startMinute,
        ).subtract(const Duration(minutes: 1));

        if (lessonReminder.isAfter(tz.TZDateTime.now(tz.local))) {
          await _plugin.zonedSchedule(
            id: 1 + dayIndex * 100 + period,
            title: 'Dersin başlamak üzere',
            body: '${entry['lesson']} dersi 1 dakika sonra başlayacak.',
            scheduledDate: lessonReminder,
            notificationDetails: _details(vibration),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }

        // Günün son dersi mi?
        final isLastLesson = i == dayLessons.length - 1;

        // Ders bitmeden 1 dakika önce bildirim.
        final breakReminder = _nextOccurrence(
          dayIndex + 1,
          endHour,
          endMinute,
        ).subtract(const Duration(minutes: 1));

        if (breakReminder.isAfter(tz.TZDateTime.now(tz.local))) {
          await _plugin.zonedSchedule(
            id: 1001 + dayIndex * 100 + period,
            title: isLastLesson
                ? 'Dersleriniz bitti'
                : 'Teneffüs yaklaşıyor',
            body: isLastLesson
                ? 'Bugünkü ders programınız tamamlandı.'
                : '${entry['lesson']} dersinin bitmesine 1 dakika kaldı.',
            scheduledDate: breakReminder,
            notificationDetails: _details(vibration),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    }
  }
}
