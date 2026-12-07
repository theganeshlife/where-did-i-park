import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'models.dart';
import 'utils.dart';

/// Local notifications only — nothing is sent to a server.
/// In the browser there are no notifications; the app shows its prompts in-page.
class Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _limitId = 100;
  static const _proximityId = 200;

  /// Set when the user opens the app from a "you're back at your vehicle" alert.
  final ValueNotifier<String?> tappedPayload = ValueNotifier(null);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static final _vibration = Int64List.fromList([0, 250, 150, 250]);

  static final _proximityChannel = AndroidNotificationChannel(
    'proximity_v1',
    'Near my vehicle',
    description: 'A short ting when I move 15 m away from my parked vehicle or come back to it.',
    importance: Importance.high,
    playSound: true,
    sound: const RawResourceAndroidNotificationSound('ting'),
    enableVibration: true,
    vibrationPattern: _vibration,
  );

  static const _limitChannel = AndroidNotificationChannel(
    'time_limit_v1',
    'Parking time limit',
    description: 'A reminder 15 minutes before my parking time runs out.',
    importance: Importance.high,
  );

  Future<void> init() async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: (r) => tappedPayload.value = r.payload,
    );
    await _android?.createNotificationChannel(_proximityChannel);
    await _android?.createNotificationChannel(_limitChannel);
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      tappedPayload.value = launch!.notificationResponse?.payload;
    }
  }

  Future<void> requestPermission() async {
    if (kIsWeb) return;
    try {
      await _android?.requestNotificationsPermission();
    } catch (_) {}
  }

  Future<void> proximity({required bool leftVehicle, required String vehicleName}) async {
    if (kIsWeb) return;
    final title = leftVehicle ? 'Spot saved' : "Back at my $vehicleName";
    final body = leftVehicle
        ? "I'm now more than 15 m from my $vehicleName. Tap to see where it is."
        : 'Tap to end this parking and save it to my history.';
    await _plugin.show(
      _proximityId,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _proximityChannel.id,
          _proximityChannel.name,
          channelDescription: _proximityChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('ting'),
          enableVibration: true,
          vibrationPattern: _vibration,
          category: AndroidNotificationCategory.reminder,
        ),
      ),
      payload: leftVehicle ? 'left' : 'back',
    );
  }

  /// Schedules the "15 minutes left" reminder for a session with a time limit.
  Future<void> scheduleLimit(ParkingSession s, String vehicleName) async {
    if (kIsWeb) return;
    await cancelLimit();
    final expiry = s.expiryTime;
    if (expiry == null) return;
    final now = DateTime.now();
    if (!expiry.isAfter(now)) return;
    var when = expiry.subtract(const Duration(minutes: 15));
    if (when.isBefore(now.add(const Duration(seconds: 5)))) when = now.add(const Duration(seconds: 5));
    final left = expiry.difference(when);
    var exact = false;
    try {
      exact = await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {}
    try {
      await _plugin.zonedSchedule(
        _limitId,
        'Parking time almost up',
        'My $vehicleName can stay until ${fmtClock(expiry)} — ${fmtSpan(left)} left.',
        tz.TZDateTime.from(when.toUtc(), tz.UTC),
        NotificationDetails(
          android: AndroidNotificationDetails(
            _limitChannel.id,
            _limitChannel.name,
            channelDescription: _limitChannel.description,
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
        ),
        androidScheduleMode:
            exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'limit',
      );
    } catch (e) {
      debugPrint('Could not schedule reminder: $e');
    }
  }

  Future<void> cancelLimit() async {
    if (kIsWeb) return;
    await _plugin.cancel(_limitId);
  }

  Future<bool> canUseExactAlarms() async {
    if (kIsWeb) return true;
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> requestExactAlarms() async {
    if (kIsWeb) return;
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (_) {}
  }
}
