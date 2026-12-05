import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Everything is stored on the phone only. Nothing leaves the device except
/// the map tiles and route requests sent to Google Maps.
class ParkStore extends ChangeNotifier {
  ParkStore._(this._prefs);

  static Future<ParkStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ParkStore._(prefs).._read();
  }

  final SharedPreferences _prefs;
  final _rand = Random();

  List<Vehicle> vehicles = [];
  List<ParkingSession> sessions = []; // newest first
  String? defaultVehicleId;

  SharedPreferences get prefs => _prefs;

  ParkingSession? get active {
    for (final s in sessions) {
      if (s.isActive) return s;
    }
    return null;
  }

  ParkingSession? byId(String id) {
    for (final s in sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  Vehicle vehicleById(String? id) {
    for (final v in vehicles) {
      if (v.id == id) return v;
    }
    return Vehicle.fallback;
  }

  Vehicle? get defaultVehicle {
    if (vehicles.isEmpty) return null;
    for (final v in vehicles) {
      if (v.id == defaultVehicleId) return v;
    }
    return vehicles.first;
  }

  // ---------- parking ----------

  Future<ParkingSession> park({
    required double lat,
    required double lng,
    double? accuracy,
    String? vehicleId,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final previous = active;
    if (previous != null) _put(previous.copyWith(endedAt: now));
    final s = ParkingSession(
      id: _newId(),
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      vehicleId: vehicleId,
      parkedAt: now,
    );
    _put(s);
    _fillAddress(s.id, lat, lng);
    return s;
  }

  void update(ParkingSession s) => _put(s);

  void endActive() {
    final a = active;
    if (a == null) return;
    _put(a.copyWith(endedAt: DateTime.now().millisecondsSinceEpoch));
  }

  void deleteSession(String id) {
    final s = byId(id);
    if (s?.photoPath != null) {
      try {
        File(s!.photoPath!).deleteSync();
      } catch (_) {}
    }
    sessions.removeWhere((x) => x.id == id);
    _save();
    notifyListeners();
  }

  // ---------- vehicles ----------

  Vehicle newVehicle() => Vehicle(id: _newId(), name: '', type: VehicleType.sedan, color: 0xFFBFC3C7);

  void upsertVehicle(Vehicle v) {
    final i = vehicles.indexWhere((x) => x.id == v.id);
    if (i >= 0) {
      vehicles[i] = v;
    } else {
      vehicles.add(v);
      if (vehicles.length == 1) defaultVehicleId = v.id;
    }
    _save();
    notifyListeners();
  }

  void deleteVehicle(String id) {
    vehicles.removeWhere((v) => v.id == id);
    if (defaultVehicleId == id) defaultVehicleId = vehicles.isEmpty ? null : vehicles.first.id;
    _save();
    notifyListeners();
  }

  void setDefaultVehicle(String id) {
    defaultVehicleId = id;
    _save();
    notifyListeners();
  }

  // ---------- internals ----------

  void _put(ParkingSession s) {
    final i = sessions.indexWhere((x) => x.id == s.id);
    if (i >= 0) {
      sessions[i] = s;
    } else {
      sessions.insert(0, s);
    }
    _save();
    notifyListeners();
  }

  String _newId() =>
      DateTime.now().microsecondsSinceEpoch.toRadixString(36) + _rand.nextInt(1 << 30).toRadixString(36);

  void _read() {
    try {
      final v = _prefs.getString('vehicles');
      final s = _prefs.getString('sessions');
      if (v != null) {
        vehicles = (jsonDecode(v) as List).map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      }
      if (s != null) {
        sessions = (jsonDecode(s) as List)
            .map((e) => ParkingSession.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
          ..sort((a, b) => b.parkedAt.compareTo(a.parkedAt));
      }
      defaultVehicleId = _prefs.getString('defaultVehicle');
    } catch (e) {
      debugPrint('Could not read saved data: $e');
    }
  }

  void _save() {
    _prefs.setString('vehicles', jsonEncode(vehicles.map((v) => v.toJson()).toList()));
    _prefs.setString('sessions', jsonEncode(sessions.map((s) => s.toJson()).toList()));
    if (defaultVehicleId == null) {
      _prefs.remove('defaultVehicle');
    } else {
      _prefs.setString('defaultVehicle', defaultVehicleId!);
    }
  }

  Future<void> _fillAddress(String id, double lat, double lng) async {
    try {
      final marks = await placemarkFromCoordinates(lat, lng);
      if (marks.isEmpty) return;
      final p = marks.first;
      final parts = <String>[];
      for (final part in [p.street, p.subLocality, p.locality, p.administrativeArea]) {
        final t = part?.trim() ?? '';
        if (t.isNotEmpty && !parts.contains(t)) parts.add(t);
        if (parts.length == 2) break;
      }
      final s = byId(id);
      if (parts.isNotEmpty && s != null) _put(s.copyWith(address: parts.join(', ')));
    } catch (_) {
      // Address is optional; coordinates are always saved.
    }
  }
}
