import 'dart:convert';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

class DailyNotificationService {
  static const int serviceId = 2000;

  static void initialize() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'daily_lesson_notification',
        channelName: 'Günlük Ders Bildirimi',
        channelDescription: 'Günlük ders ve teneffüs durumunu gösterir.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
      ),
    );
  }

  
  static Future<void> start({
    required List<Map<String, dynamic>> schedule,
    required List<String> periods,
    required List<String> days,
    required bool vibration,
  }) async {
    final now = DateTime.now();
    final today = _todayName(now);

    if (!days.contains(today)) {
      await stop();
      return;
    }

    final entries = _buildEntries(
      schedule,
      periods,
      today,
      now,
    );

    if (entries.isEmpty) {
      await stop();
      return;
    }

    final firstStart = entries.first['start'] as DateTime;
    final lastEnd = entries.last['end'] as DateTime;

    final notificationStart =
        firstStart.subtract(const Duration(minutes: 30));
    final notificationEnd =
        lastEnd.add(const Duration(minutes: 10));

    if (now.isBefore(notificationStart) ||
        now.isAfter(notificationEnd)) {
      await stop();
      return;
    }

    // Servis zaten çalışıyorsa tekrar başlatma.
    if (await FlutterForegroundTask.isRunningService) {
      return;
    }

    await FlutterForegroundTask.saveData(
      key: 'daily_schedule',
      value: jsonEncode(schedule),
    );

    await FlutterForegroundTask.saveData(
      key: 'daily_periods',
      value: jsonEncode(periods),
    );

    await FlutterForegroundTask.saveData(
      key: 'daily_days',
      value: jsonEncode(days),
    );

    await FlutterForegroundTask.saveData(
      key: 'daily_vibration',
      value: vibration,
    );

    await FlutterForegroundTask.startService(
      serviceId: serviceId,
      notificationTitle: 'Ders Programım',
      notificationText: 'Günlük ders durumunuz hazırlanıyor.',
      callback: dailyNotificationCallback,
    );
  }

  static Future<void> refresh({
    required List<Map<String, dynamic>> schedule,
    required List<String> periods,
    required List<String> days,
    required bool vibration,
  }) async {
    await stop();

    await start(
      schedule: schedule,
      periods: periods,
      days: days,
      vibration: vibration,
    );
  }

  static Future<void> stop() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  static String _todayName(DateTime date) {
    const names = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    return names[date.weekday - 1];
  }

  static List<Map<String, dynamic>> _buildEntries(
    List<Map<String, dynamic>> schedule,
    List<String> periods,
    String today,
    DateTime date,
  ) {
    final lessons = schedule
        .where((item) => item['day'] == today)
        .toList()
      ..sort(
        (a, b) => (a['period'] as int).compareTo(
          b['period'] as int,
        ),
      );

    final entries = <Map<String, dynamic>>[];

    for (final lesson in lessons) {
      final period = lesson['period'];
      if (period is! int || period < 1 || period > periods.length) {
        continue;
      }

      final parts = periods[period - 1].split(' - ');
      if (parts.length != 2) continue;

      final start = _parseTime(date, parts[0]);
      final end = _parseTime(date, parts[1]);

      if (start == null || end == null || !end.isAfter(start)) {
        continue;
      }

      entries.add({
        'lesson': lesson['lesson'] ?? 'Ders',
        'grade': lesson['grade'] ?? '',
        'section': lesson['section'] ?? '',
        'start': start,
        'end': end,
      });
    }

    entries.sort(
      (a, b) => (a['start'] as DateTime).compareTo(
        b['start'] as DateTime,
      ),
    );

    return entries;
  }

  static DateTime? _parseTime(DateTime date, String value) {
    final parts = value.trim().split(':');
    if (parts.length != 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }

    return DateTime(date.year, date.month, date.day, hour, minute);
  }
}

@pragma('vm:entry-point')
void dailyNotificationCallback() {
  FlutterForegroundTask.setTaskHandler(DailyLessonTaskHandler());
}

class DailyLessonTaskHandler extends TaskHandler {
  List<Map<String, dynamic>> _schedule = [];
  List<String> _periods = [];
  List<String> _days = [];

  @override
  Future<void> onStart(
    DateTime timestamp,
    TaskStarter starter,
  ) async {
    final scheduleData =
        await FlutterForegroundTask.getData(key: 'daily_schedule');
    final periodsData =
        await FlutterForegroundTask.getData(key: 'daily_periods');
    final daysData =
        await FlutterForegroundTask.getData(key: 'daily_days');

    if (scheduleData is String) {
      _schedule = List<Map<String, dynamic>>.from(
        (jsonDecode(scheduleData) as List).map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    }

    if (periodsData is String) {
      _periods = List<String>.from(jsonDecode(periodsData));
    }

    if (daysData is String) {
      _days = List<String>.from(jsonDecode(daysData));
    }

    _updateNotification(timestamp);
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    _updateNotification(timestamp);
  }

  void _updateNotification(DateTime now) {
    const weekdayNames = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];

    final today = weekdayNames[now.weekday - 1];

    if (!_days.contains(today)) {
      FlutterForegroundTask.stopService();
      return;
    }

    final entries = DailyNotificationService._buildEntries(
      _schedule,
      _periods,
      today,
      now,
    );

    if (entries.isEmpty) {
      FlutterForegroundTask.stopService();
      return;
    }

    final firstStart = entries.first['start'] as DateTime;
    final lastEnd = entries.last['end'] as DateTime;

    final notificationStart =
        firstStart.subtract(const Duration(minutes: 30));
    final notificationEnd =
        lastEnd.add(const Duration(minutes: 10));

    if (now.isBefore(notificationStart) ||
        now.isAfter(notificationEnd)) {
      FlutterForegroundTask.stopService();
      return;
    }

    if (now.isAfter(lastEnd)) {
      FlutterForegroundTask.updateService(
        notificationTitle: 'Dersleriniz bitti',
        notificationText: 'Bugünkü ders programınız tamamlandı.',
      );
      return;
    }

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final start = entry['start'] as DateTime;
      final end = entry['end'] as DateTime;

      if (!now.isBefore(start) && now.isBefore(end)) {
        final remaining = end.difference(now);
        final className = '${entry['grade']} ${entry['section']}';

        FlutterForegroundTask.updateService(
          notificationTitle: '${entry['lesson']} dersi',
          notificationText:
              '$className • Dersin bitmesine ${_formatDuration(remaining)} kaldı.',
        );
        return;
      }

      if (now.isBefore(start)) {
        final previousEnd = i == 0
            ? notificationStart
            : entries[i - 1]['end'] as DateTime;

        if (!now.isBefore(previousEnd)) {
          final remaining = start.difference(now);

          FlutterForegroundTask.updateService(
            notificationTitle: 'Teneffüs',
            notificationText:
                'Sonraki ders ${entry['lesson']} • ${_formatDuration(remaining)} kaldı.',
          );
          return;
        }
      }
    }

    FlutterForegroundTask.updateService(
      notificationTitle: 'Ders Programım',
      notificationText: 'Günlük ders durumunuz takip ediliyor.',
    );
  }

  String _formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;

  return '$minutes dakika '
      '${seconds.toString().padLeft(2, '0')} saniye';
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onReceiveData(Object data) {}

  @override
  void onNotificationButtonPressed(String id) {}

  @override
  void onNotificationPressed() {}

  @override
  void onNotificationDismissed() {}
}
