import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

String fmtDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  final km = meters / 1000;
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
}

String fmtAgo(Duration d) {
  if (d.inMinutes < 1) return 'just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) {
    final m = d.inMinutes % 60;
    return m == 0 ? '${d.inHours} h ago' : '${d.inHours} h $m min ago';
  }
  return '${d.inDays} d ago';
}

String fmtSpan(Duration d) {
  if (d.inMinutes < 60) return '${math.max(1, d.inMinutes)} min';
  if (d.inHours < 24) {
    final m = d.inMinutes % 60;
    return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m m';
  }
  final h = d.inHours % 24;
  return h == 0 ? '${d.inDays} d' : '${d.inDays} d $h h';
}

String fmtClock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'am' : 'pm'}';
}

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String fmtDate(DateTime t) {
  final base = '${t.day} ${_months[t.month - 1]}';
  return t.year == DateTime.now().year ? base : '$base ${t.year}';
}

String fmtDay(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${_weekdays[t.weekday - 1]}, ${fmtDate(t)}';
}

String cardinal(double bearing) {
  const dirs = ['north', 'north-east', 'east', 'south-east', 'south', 'south-west', 'west', 'north-west'];
  final normalized = ((bearing % 360) + 360) % 360;
  return dirs[(normalized / 45).round() % 8];
}

/// Ways to find your way back to the vehicle. Directions open in Google Maps, which
/// handles turn-by-turn and public transport (bus, train, tram, metro, ferry).
enum TravelMode { walk, transit, drive, cycle, motorbike }

extension TravelModeX on TravelMode {
  String get label => switch (this) {
        TravelMode.walk => 'Walk',
        TravelMode.transit => 'Bus · Train · Tram',
        TravelMode.drive => 'Drive',
        TravelMode.cycle => 'Cycle',
        TravelMode.motorbike => 'Motorbike',
      };

  String get short => switch (this) {
        TravelMode.walk => 'Walk',
        TravelMode.transit => 'Transit',
        TravelMode.drive => 'Drive',
        TravelMode.cycle => 'Cycle',
        TravelMode.motorbike => 'Motorbike',
      };

  IconData get icon => switch (this) {
        TravelMode.walk => Icons.directions_walk_rounded,
        TravelMode.transit => Icons.directions_transit_rounded,
        TravelMode.drive => Icons.directions_car_rounded,
        TravelMode.cycle => Icons.directions_bike_rounded,
        TravelMode.motorbike => Icons.two_wheeler_rounded,
      };

  /// Google Maps Android navigation mode (null = not supported by navigation).
  String? get navMode => switch (this) {
        TravelMode.walk => 'w',
        TravelMode.drive => 'd',
        TravelMode.cycle => 'b',
        TravelMode.motorbike => 'l',
        TravelMode.transit => null,
      };

  String get urlMode => switch (this) {
        TravelMode.walk => 'walking',
        TravelMode.transit => 'transit',
        TravelMode.drive => 'driving',
        TravelMode.cycle => 'bicycling',
        TravelMode.motorbike => 'two-wheeler',
      };
}

/// Opens Google Maps with directions to [lat],[lng].
Future<bool> openDirections(double lat, double lng, TravelMode mode) async {
  final candidates = <Uri>[
    if (mode.navMode != null) Uri.parse('google.navigation:q=$lat,$lng&mode=${mode.navMode}'),
    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=${mode.urlMode}'),
  ];
  for (final uri in candidates) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return true;
    } catch (_) {}
  }
  return false;
}

Future<void> openLink(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}
