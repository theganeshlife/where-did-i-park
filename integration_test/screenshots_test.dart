import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:where_did_i_park/main.dart' as app;

/// Walks through the app with demo data and saves README screenshots.
/// Run with: flutter drive --driver=test_driver/integration_test.dart --target=integration_test/screenshots_test.dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester tester, int ms) async {
    // The map keeps animating (pulse), so pump in steps instead of pumpAndSettle.
    for (var t = 0; t < ms; t += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester tester, String name) async {
    // The emulator's software GPU sometimes fails to read a frame; retry.
    for (var attempt = 1; ; attempt++) {
      await tester.pump(const Duration(milliseconds: 300));
      try {
        await binding.takeScreenshot(name);
        return;
      } catch (_) {
        if (attempt == 4) rethrow;
      }
    }
  }

  testWidgets('screenshots', (tester) async {
    final now = DateTime.now();
    int ms(DateTime t) => t.millisecondsSinceEpoch;
    DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
        now.subtract(Duration(days: days, hours: hours, minutes: minutes));

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await prefs.setString('vehicles', jsonEncode([
      {'id': 'v1', 'name': 'Family car', 'type': 'suv', 'color': 0xFF2E3C55, 'plate': '1AB 2CD'},
      {'id': 'v2', 'name': 'Commuter', 'type': 'hatchback', 'color': 0xFFBFC3C7, 'plate': 'XYZ 789'},
      {'id': 'v3', 'name': 'Weekend bike', 'type': 'motorbike', 'color': 0xFF8E3B3B, 'plate': ''},
    ]));
    await prefs.setString('defaultVehicle', 'v1');
    final parked = ago(minutes: 25);
    await prefs.setString('sessions', jsonEncode([
      {
        'id': 's1', 'lat': -37.81795, 'lng': 144.96905, 'accuracy': 4.0,
        'address': 'Flinders Street, Melbourne', 'vehicleId': 'v1', 'note': 'Level 2, bay B14',
        'expiresAt': ms(parked.add(const Duration(hours: 2))), 'fullDay': false,
        'parkedAt': ms(parked), 'endedAt': null,
      },
      {
        'id': 's2', 'lat': -37.8136, 'lng': 144.9631, 'accuracy': 6.0, 'address': 'Collins Street, Melbourne',
        'vehicleId': 'v2', 'note': '', 'parkedAt': ms(ago(days: 1, hours: 3)), 'endedAt': ms(ago(days: 1, hours: 1, minutes: 10)),
      },
      {
        'id': 's3', 'lat': -37.6690, 'lng': 144.8410, 'accuracy': 5.0, 'address': 'Melbourne Airport, Tullamarine',
        'vehicleId': 'v1', 'note': 'Long term car park, row K', 'fullDay': true,
        'expiresAt': ms(DateTime(ago(days: 4).year, ago(days: 4).month, ago(days: 4).day, 23, 59)),
        'parkedAt': ms(ago(days: 4, hours: 2)), 'endedAt': ms(ago(days: 3, hours: 20)),
      },
      {
        'id': 's4', 'lat': -37.8497, 'lng': 144.9686, 'accuracy': 8.0, 'address': 'Albert Park, Melbourne',
        'vehicleId': 'v3', 'note': '', 'parkedAt': ms(ago(days: 9, hours: 5)), 'endedAt': ms(ago(days: 9, hours: 3)),
      },
    ]));

    app.main();
    await binding.convertFlutterSurfaceToImage();
    await wait(tester, 9300); // splash, location fix, map tiles
    await shot(tester, '02-map');

    await tester.tap(find.text('Take me to my vehicle'));
    await wait(tester, 900);
    await shot(tester, '03-directions');
    await tester.tapAt(const Offset(20, 80));
    await wait(tester, 700);

    await tester.tap(find.byTooltip('Photo, time limit, note'));
    await wait(tester, 900);
    await shot(tester, '04-details');
    await tester.tapAt(const Offset(20, 80));
    await wait(tester, 700);

    await tester.tap(find.byTooltip('History'));
    await wait(tester, 1500);
    await shot(tester, '05-history');

    await tester.tap(find.text('Melbourne Airport, Tullamarine'));
    await wait(tester, 4000);
    await shot(tester, '06-history-detail');
    await tester.tapAt(const Offset(20, 80));
    await wait(tester, 700);
    await tester.tap(find.byTooltip('Back'));
    await wait(tester, 800);

    await tester.tap(find.byTooltip('My vehicles'));
    await wait(tester, 1000);
    await shot(tester, '07-vehicles');

    await tester.tap(find.text('Weekend bike'));
    await wait(tester, 1000);
    await shot(tester, '08-vehicle-editor');
    await tester.tapAt(const Offset(20, 80));
    await wait(tester, 700);
    await tester.tap(find.byTooltip('Back'));
    await wait(tester, 800);

    await tester.tap(find.byTooltip('About'));
    await wait(tester, 1000);
    await shot(tester, '09-about');
  });
}
