import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// A phone notification on the follow-up day. The alarm is inexact, so it can
// come a little late, but it needs no special alarm permission.
class Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _start() async {
    if (_ready) return;
    tz.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _ready = true;
  }

  Future<void> schedule(
    int id,
    DateTime when,
    String title,
    String body,
  ) async {
    await _start();
    await _plugin.zonedSchedule(
      id: id,
      // the moment is the same in any time zone, so UTC is fine here
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'follow_up',
          'Follow-up',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }

  Future<void> cancel(int id) async {
    await _start();
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    await _start();
    await _plugin.cancelAll();
  }
}

final remindersProvider = Provider<Reminders>((ref) => Reminders());
