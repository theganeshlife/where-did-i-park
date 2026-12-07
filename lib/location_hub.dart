import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'config.dart';
import 'notifications.dart';
import 'store.dart';

enum LocateResult { ok, serviceOff, denied, deniedForever, timeout, failed }

/// Single source of the phone's position. While a vehicle is parked it runs as
/// an Android foreground service (with a visible notification) so the 15 m
/// "moved away" / "back at your vehicle" alerts work with the screen off.
class LocationHub extends ChangeNotifier {
  LocationHub(this.store, this.notifier) {
    store.addListener(_onStore);
    _activeId = store.active?.id;
  }

  final ParkStore store;
  final Notifier notifier;

  Position? position;
  bool permitted = false;

  StreamSubscription<Position>? _sub;
  bool _foreground = false;
  String? _activeId;

  /// null = not known yet, false = at the vehicle, true = moved away.
  bool? _away;
  int _streak = 0;

  /// Set when the user comes back within 15 m: the UI asks whether to end parking.
  final ValueNotifier<bool> backAtVehicle = ValueNotifier(false);

  bool get isAway => _away ?? false;

  double? distanceToActive() {
    final p = position;
    final a = store.active;
    if (p == null || a == null) return null;
    return Geolocator.distanceBetween(p.latitude, p.longitude, a.lat, a.lng);
  }

  Future<LocateResult> ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) return LocateResult.serviceOff;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.deniedForever) return LocateResult.deniedForever;
    if (p == LocationPermission.denied) return LocateResult.denied;
    permitted = true;
    return LocateResult.ok;
  }

  Future<LocateResult> locate() async {
    final r = await ensurePermission();
    if (r != LocateResult.ok) return r;
    _restart();
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: kIsWeb
            ? const LocationSettings(accuracy: LocationAccuracy.best, timeLimit: Duration(seconds: 15))
            : AndroidSettings(accuracy: LocationAccuracy.best, timeLimit: const Duration(seconds: 15)),
      );
      _onPosition(p);
      return LocateResult.ok;
    } on TimeoutException {
      return LocateResult.timeout;
    } catch (_) {
      return LocateResult.failed;
    }
  }

  /// Called right after "I parked here": the user is standing at the vehicle.
  void markAtVehicle() {
    _away = false;
    _streak = 0;
    backAtVehicle.value = false;
  }

  void _onStore() {
    final id = store.active?.id;
    if (id != _activeId) {
      _activeId = id;
      if (id == null) {
        _away = null;
        backAtVehicle.value = false;
      }
      if (permitted) _restart();
    }
  }

  void _restart() {
    final wantForeground = store.active != null;
    if (_sub != null && wantForeground == _foreground) return;
    _sub?.cancel();
    _foreground = wantForeground;
    _sub = Geolocator.getPositionStream(
      locationSettings: kIsWeb
          ? const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 1)
          : AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 1,
        intervalDuration: const Duration(seconds: 2),
        foregroundNotificationConfig: wantForeground
            ? const ForegroundNotificationConfig(
                notificationTitle: AppConfig.appName,
                notificationText: 'Keeping an eye on my parked vehicle',
                enableWakeLock: true,
                setOngoing: true,
              )
            : null,
      ),
    ).listen(_onPosition, onError: (_) {});
  }

  void _onPosition(Position p) {
    position = p;
    notifyListeners();
    _checkProximity(p);
  }

  void _checkProximity(Position p) {
    final a = store.active;
    if (a == null || p.accuracy > 35) return;
    final d = Geolocator.distanceBetween(p.latitude, p.longitude, a.lat, a.lng);
    const r = AppConfig.nearRadius;
    if (_away == null) {
      _away = d > r;
      return;
    }
    // Two readings in a row on the other side of the line, so GPS jitter
    // right at 15 m doesn't ting twice.
    final crossed = _away! ? d <= r : d > r;
    if (!crossed) {
      _streak = 0;
      return;
    }
    if (++_streak < 2) return;
    _streak = 0;
    _away = !_away!;
    final name = store.vehicleById(a.vehicleId).displayName;
    notifier.proximity(leftVehicle: _away!, vehicleName: name);
    if (!_away!) backAtVehicle.value = true;
  }

  @override
  void dispose() {
    _sub?.cancel();
    store.removeListener(_onStore);
    super.dispose();
  }
}
