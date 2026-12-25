import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The time a pickup-day reminder should fire: 9 in the morning of the chosen
/// day. Pure, so the rule can be tested without a phone.
DateTime? reminderTimeFor(DateTime pickupDay, DateTime now) {
  final at = DateTime(pickupDay.year, pickupDay.month, pickupDay.day, 9);
  return at.isAfter(now) ? at : null;
}

/// Local pickup-day reminders. Nothing leaves the phone and nothing is paid for:
/// the notification is scheduled on the device itself.
///
/// Two Android facts decide the design, both of them reasons a reminder can
/// silently never fire:
///  * Android 13+ needs the POST_NOTIFICATIONS permission granted at runtime.
///  * Android 14+ denies exact alarms by default, so an exact schedule can throw
///    or never fire. A pickup-day reminder does not need the exact minute, so it
///    is scheduled inexact and while the phone is idle, which needs no extra
///    permission.
class Reminders {
  static const channelId = 'pickup_reminders';
  static const pickupReminderId = 1001;

  final FlutterLocalNotificationsPlugin _plugin;
  Reminders({FlutterLocalNotificationsPlugin? plugin}) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher'));
    await _plugin.initialize(settings: settings);
    _ready = true;
  }

  /// Asks for the notification permission at the moment the user sets a
  /// reminder, which is when the request makes sense to them.
  Future<bool> askPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<bool> hasPermission() async {
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.areNotificationsEnabled() ?? false;
  }

  Future<void> schedulePickup({
    required DateTime at,
    required String title,
    required String body,
  }) async {
    await init();
    await _plugin.zonedSchedule(
      id: pickupReminderId,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Pickup day',
          channelDescription: 'A reminder on the morning of a pickup you asked for',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelPickup() async {
    await init();
    await _plugin.cancel(id: pickupReminderId);
  }
}
