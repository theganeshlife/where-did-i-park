import 'package:flutter/material.dart';

enum VehicleType { sedan, hatchback, suv, pickup, van, truck, motorbike, scooter }

extension VehicleTypeX on VehicleType {
  String get label => switch (this) {
        VehicleType.sedan => 'Sedan',
        VehicleType.hatchback => 'Hatchback',
        VehicleType.suv => 'SUV',
        VehicleType.pickup => 'Pickup',
        VehicleType.van => 'Van',
        VehicleType.truck => 'Truck',
        VehicleType.motorbike => 'Motorbike',
        VehicleType.scooter => 'Scooter',
      };
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.name,
    required this.type,
    required this.color,
    this.plate = '',
  });

  /// Used when no vehicle has been added yet.
  static const fallback = Vehicle(
    id: '_default',
    name: '',
    type: VehicleType.sedan,
    color: 0xFF44484D,
  );

  final String id;
  final String name;
  final VehicleType type;
  final int color;
  final String plate;

  Color get paint => Color(color);
  String get iconKey => '${type.name}_$color';
  String get displayName => name.isEmpty ? type.label : name;

  Vehicle copyWith({String? name, VehicleType? type, int? color, String? plate}) => Vehicle(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        color: color ?? this.color,
        plate: plate ?? this.plate,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'type': type.name, 'color': color, 'plate': plate};

  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? '',
        type: VehicleType.values.firstWhere((t) => t.name == j['type'], orElse: () => VehicleType.sedan),
        color: (j['color'] as num?)?.toInt() ?? 0xFF44484D,
        plate: (j['plate'] as String?) ?? '',
      );
}

class ParkingSession {
  const ParkingSession({
    required this.id,
    required this.lat,
    required this.lng,
    required this.parkedAt,
    this.accuracy,
    this.address,
    this.vehicleId,
    this.note = '',
    this.photoPath,
    this.expiresAt,
    this.fullDay = false,
    this.endedAt,
  });

  final String id;
  final double lat;
  final double lng;
  final double? accuracy;
  final String? address;
  final String? vehicleId;
  final String note;
  final String? photoPath;

  /// When the permitted parking time runs out (null = no limit).
  final int? expiresAt;
  final bool fullDay;
  final int parkedAt;
  final int? endedAt;

  bool get isActive => endedAt == null;
  DateTime get parkedTime => DateTime.fromMillisecondsSinceEpoch(parkedAt);
  DateTime? get endedTime => endedAt == null ? null : DateTime.fromMillisecondsSinceEpoch(endedAt!);
  DateTime? get expiryTime => expiresAt == null ? null : DateTime.fromMillisecondsSinceEpoch(expiresAt!);
  Duration get duration => (endedTime ?? DateTime.now()).difference(parkedTime);
  String get place => address ?? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}';

  ParkingSession copyWith({
    String? address,
    String? note,
    String? photoPath,
    bool clearPhoto = false,
    int? expiresAt,
    bool clearExpiry = false,
    bool? fullDay,
    int? endedAt,
  }) =>
      ParkingSession(
        id: id,
        lat: lat,
        lng: lng,
        accuracy: accuracy,
        vehicleId: vehicleId,
        parkedAt: parkedAt,
        address: address ?? this.address,
        note: note ?? this.note,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
        fullDay: fullDay ?? this.fullDay,
        endedAt: endedAt ?? this.endedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'address': address,
        'vehicleId': vehicleId,
        'note': note,
        'photoPath': photoPath,
        'expiresAt': expiresAt,
        'fullDay': fullDay,
        'parkedAt': parkedAt,
        'endedAt': endedAt,
      };

  factory ParkingSession.fromJson(Map<String, dynamic> j) => ParkingSession(
        id: j['id'] as String,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        accuracy: (j['accuracy'] as num?)?.toDouble(),
        address: j['address'] as String?,
        vehicleId: j['vehicleId'] as String?,
        note: (j['note'] as String?) ?? '',
        photoPath: j['photoPath'] as String?,
        expiresAt: (j['expiresAt'] as num?)?.toInt(),
        fullDay: (j['fullDay'] as bool?) ?? false,
        parkedAt: (j['parkedAt'] as num).toInt(),
        endedAt: (j['endedAt'] as num?)?.toInt(),
      );
}
